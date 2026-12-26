package com.ryanheise.just_audio;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.List;
import org.junit.Test;

public class VolumeBoostTest {
    private final List<String> calls = new ArrayList<>();
    private final ArrayDeque<Runnable> planned = new ArrayDeque<>();
    private String broken = "";

    private void call(String name) {
        if (!broken.isEmpty() && name.startsWith(broken)) {
            throw new RuntimeException("AudioEffect: set/get parameter error");
        }
        calls.add(name);
    }

    private final VolumeBoost boost = new VolumeBoost(session -> {
        call("create " + session);
        return new VolumeBoost.Effect() {
            @Override
            public void setTargetGain(int millibels) {
                call("gain " + millibels);
            }

            @Override
            public void setEnabled(boolean enabled) {
                call("enabled " + enabled);
            }

            @Override
            public void release() {
                call("release");
            }
        };
    }, (milliseconds, task) -> planned.add(task));

    private void turnOn() {
        boost.setTargetGain(600);
        boost.setEnabled(true);
    }

    @Test
    public void withoutABoostTheEffectIsNeverCreated() {
        broken = "create";
        boost.setSession(1);
        boost.setTargetGain(0);
        boost.setEnabled(true);
        boost.setEnabled(false);
        boost.setSession(2);
        boost.release();
        assertTrue(calls.isEmpty());
        assertTrue(planned.isEmpty());
    }

    @Test
    public void followsTheSession() {
        turnOn();
        boost.setSession(1);
        boost.setSession(2);
        boost.setEnabled(false);
        assertEquals(
            List.of("create 1", "gain 600", "enabled true", "release",
                "create 2", "gain 600", "enabled true", "release"),
            calls);
    }

    @Test
    public void everyRefusedCallIsSurvivedAndTriedAgain() {
        for (String step : new String[] {"create", "gain", "enabled"}) {
            broken = step;
            turnOn();
            boost.setSession(7);
            assertFalse(step, boost.isActive());
            broken = "";
            planned.remove().run();
            assertTrue(step, boost.isActive());
            boost.release();
            assertFalse(step, boost.isActive());
        }
    }

    @Test
    public void refusedReleaseIsSurvived() {
        turnOn();
        boost.setSession(1);
        broken = "release";
        boost.setSession(2);
        assertTrue(boost.isActive());
        boost.release();
        assertFalse(boost.isActive());
    }

    @Test
    public void givesUpAfterAWhile() {
        broken = "gain";
        turnOn();
        boost.setSession(1);
        int tries = 0;
        for (; !planned.isEmpty(); tries++) planned.remove().run();
        assertEquals(5, tries);
        assertFalse(boost.isActive());
    }

    @Test
    public void aRetryForAnOldSessionDoesNothing() {
        broken = "gain";
        turnOn();
        boost.setSession(1);
        Runnable old = planned.remove();
        broken = "";
        boost.release();
        old.run();
        assertFalse(boost.isActive());
    }
}
