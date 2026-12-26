package com.ryanheise.just_audio;

import android.media.audiofx.LoudnessEnhancer;

/**
 * Added to just_audio by Renolation Music. Keeps a LoudnessEnhancer on the current audio session.
 *
 * <p>Android refuses calls to an effect, or kills it, while an output is being closed or replaced, and
 * reports that with unchecked exceptions. The song matters more: nothing here ever throws. The effect
 * only exists while it is wanted, so songs without a boost never depend on it.
 */
final class VolumeBoost {
    interface Effect {
        void setTargetGain(int millibels);

        void setEnabled(boolean enabled);

        void release();
    }

    interface Factory {
        Effect create(int session);
    }

    interface Scheduler {
        void after(int milliseconds, Runnable task);
    }

    private static final int MAX_RETRIES = 5;
    private static final int RETRY_MILLISECONDS = 400;

    private final Factory factory;
    private final Scheduler scheduler;
    private Integer session;
    private int millibels;
    private boolean isEnabled;
    private Effect effect;
    private int retries;
    /** A retry planned for an older state does nothing. */
    private int generation;

    VolumeBoost(Factory factory, Scheduler scheduler) {
        this.factory = factory;
        this.scheduler = scheduler;
    }

    /** Null when there is no session. */
    void setSession(Integer session) {
        drop();
        this.session = session;
        restart();
    }

    void setTargetGain(int millibels) {
        if (this.millibels == millibels) return;
        this.millibels = millibels;
        restart();
    }

    void setEnabled(boolean enabled) {
        if (isEnabled == enabled) return;
        isEnabled = enabled;
        restart();
    }

    void release() {
        setSession(null);
    }

    boolean isActive() {
        return effect != null;
    }

    private void restart() {
        generation++;
        retries = 0;
        apply();
    }

    private void apply() {
        if (session == null || !isEnabled || millibels <= 0) {
            drop();
            return;
        }
        try {
            if (effect == null) effect = factory.create(session);
            effect.setTargetGain(millibels);
            effect.setEnabled(true);
        } catch (RuntimeException | LinkageError e) {
            drop();
            if (retries++ >= MAX_RETRIES) return;
            int planned = generation;
            scheduler.after(RETRY_MILLISECONDS, () -> {
                if (planned == generation) apply();
            });
        }
    }

    private void drop() {
        Effect old = effect;
        effect = null;
        if (old == null) return;
        try {
            old.release();
        } catch (RuntimeException e) {
            // Already gone.
        }
    }

    static Effect loudnessEnhancer(int session) {
        LoudnessEnhancer enhancer = new LoudnessEnhancer(session);
        return new Effect() {
            @Override
            public void setTargetGain(int millibels) {
                enhancer.setTargetGain(millibels);
            }

            @Override
            public void setEnabled(boolean enabled) {
                enhancer.setEnabled(enabled);
            }

            @Override
            public void release() {
                enhancer.release();
            }
        };
    }
}
