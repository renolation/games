# Thông tin một app Flutter trong repo, đọc thẳng từ mã nguồn của app để không
# phải khai báo lại tên gói hay phiên bản ở nơi thứ hai.
class PlayApp
  ROOT = File.expand_path("..", __dir__)
  LISTING_LIMITS = { "title" => 30, "short_description" => 80, "full_description" => 4000 }.freeze
  CHANGELOG_LIMIT = 500

  attr_reader :name

  def self.all
    Dir.glob(File.join(ROOT, "*", "CLAUDE.md")).map { |path| new(File.basename(File.dirname(path))) }.sort_by(&:name)
  end

  def initialize(name)
    @name = name
  end

  def dir
    File.join(ROOT, name)
  end

  def android?
    File.exist?(File.join(dir, "pubspec.yaml")) && !gradle_file.nil?
  end

  def package_name
    File.read(gradle_file)[/^\s*applicationId\s*=?\s*["']([^"']+)["']/, 1]
  end

  def version_name
    version[0]
  end

  def version_code
    version[1].to_i
  end

  def metadata_path
    File.join(dir, "android", "fastlane", "metadata", "android")
  end

  def aab_path
    File.join(dir, "build", "app", "outputs", "bundle", "release", "app-release.aab")
  end

  # Mỗi app có thể ghim một bản Flutter khác nhau.
  def flutter
    properties = File.join(dir, "android", "local.properties")
    sdk = File.exist?(properties) ? File.read(properties)[/^flutter\.sdk=(.+)$/, 1] : nil
    sdk ? File.join(sdk.strip, "bin", "flutter") : "flutter"
  end

  def languages
    Dir.children(metadata_path).select { |child| File.directory?(File.join(metadata_path, child)) }.sort
  rescue Errno::ENOENT
    []
  end

  def changelog?
    languages.any? do |language|
      [version_code, "default"].any? { |file| File.exist?(File.join(metadata_path, language, "changelogs", "#{file}.txt")) }
    end
  end

  # Những thứ khiến Play chắc chắn từ chối bản build.
  def build_problems
    return ["chưa có dự án Flutter cho Android"] unless android?

    problems = []
    problems << "tên gói vẫn là mẫu (#{package_name.inspect})" if package_name.nil? || package_name.start_with?("com.example")
    problems << "pubspec.yaml thiếu số build, ví dụ 1.0.0+1" if version_code < 1
    problems << "thiếu android/key.properties (khóa upload)" unless File.exist?(File.join(dir, "android", "key.properties"))
    problems << "bản release đang ký bằng khóa debug" if File.read(gradle_file).match?(/^\s*signingConfig\s*=?\s*signingConfigs\.(getByName\("debug"\)|debug)/)
    problems
  end

  def listing_problems
    return ["chưa có nội dung trang cửa hàng"] if languages.empty?

    languages.flat_map do |language|
      folder = File.join(metadata_path, language)
      problems = LISTING_LIMITS.filter_map { |field, limit| text_problem(folder, "#{field}.txt", limit) }
      changelogs = Dir.glob(File.join(folder, "changelogs", "*.txt"))
      problems += changelogs.filter_map { |path| text_problem(folder, "changelogs/#{File.basename(path)}", CHANGELOG_LIMIT) }
      problems.map { |problem| "#{language}/#{problem}" }
    end
  end

  private

  def gradle_file
    %w[build.gradle.kts build.gradle].map { |file| File.join(dir, "android", "app", file) }.find { |path| File.exist?(path) }
  end

  def version
    pubspec = File.read(File.join(dir, "pubspec.yaml"), encoding: "UTF-8")
    (pubspec[/^version:\s*(\S+)/, 1] || "").split("+", 2).then { |parts| [parts[0], parts[1]] }
  end

  def text_problem(folder, file, limit)
    path = File.join(folder, file)
    return "#{file} chưa có" unless File.exist?(path)

    length = File.read(path, encoding: "UTF-8").strip.length
    return "#{file} đang trống" if length.zero?

    "#{file} dài #{length} ký tự, tối đa #{limit}" if length > limit
  end
end
