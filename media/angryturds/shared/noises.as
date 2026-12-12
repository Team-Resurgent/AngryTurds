// Every sound Angry Turds makes, made from numbers as the game starts: no files to record, and every fart a little
// different. Each is a Samples at 48000 a second, one channel.

namespace Noises
{
    const float Rate = 48000;
    const float Turn = 6.2831853f;

    // AngelScript has no exp of its own.
    float exp(float x)
    {
        return pow(2.7182818f, x);
    }

    // How much of the way a one-pole low pass moves towards its input each sample, for a cutoff in hertz.
    float pass(float hertz)
    {
        return 1 - exp(-Turn * hertz / Rate);
    }

    // A fart: a buzzing pulse, the pitch wobbling as lips do, with a wet hiss mixed in as wanted, and fluttering
    // breaks. base is its pitch in hertz, wet from 0 (a clean toot) to 1 (don't ask).
    // A sound from shared/sounds, made ahead of time by tools/make_sounds.py; null if it isn't there, for the
    // game to make its own instead.
    Samples@ file(const string &in name)
    {
        return Assets::samples("shared:sounds/" + name + ".wav");
    }

    // The fly's buzz and the flush, from their files if they are there.
    Samples@ fly()
    {
        Samples@ s = file("buzz");
        return s is null ? buzz() : s;
    }

    Samples@ flushed()
    {
        Samples@ s = file("flush");
        return s is null ? flush() : s;
    }

    Samples@ fart(float base, float seconds, float wet, float flutter = 1)
    {
        uint frames = uint(Rate * seconds);
        Samples@ s = Samples(frames);
        float phase = 0, tone = 0, hiss = 0, wobble = random(0, Turn), gap = 1;
        float wobbleRate = random(4, 9), flutterRate = random(18, 34) * flutter;
        for (uint i = 0; i < frames; i++)
        {
            float t = float(i) / float(frames), time = float(i) / Rate;
            float f = base * (1.08f - 0.35f * t) * (1 + 0.2f * sin(time * Turn * wobbleRate + wobble)) + random(-6, 6);
            phase += f / Rate;
            if (phase >= 1)
            {
                phase -= 1;
                // Now and then the lips close for a moment.
                gap = random() < 0.04f * wet + 0.01f ? 0.15f : 1.0f;
            }
            float pulse = phase < 0.22f ? 1.0f : -0.28f;
            tone += (pulse - tone) * pass(900 + 1400 * (1 - t));
            hiss += (random(-1, 1) - hiss) * pass(1800);
            float lips = 0.65f + 0.35f * sin(time * Turn * flutterRate);
            float envelope = min(1.0f, time / 0.015f) * (t > 0.8f ? (1 - t) / 0.2f : 1.0f);
            float v = (tone * (1 - wet * 0.4f) + hiss * wet * 0.9f * (0.5f + 0.5f * lips)) * lips * gap * envelope;
            s.set(i, clamp(v * 0.9f, -1, 1));
        }
        return s;
    }

    // A splat: a thump and a wet burst of noise that closes up quickly.
    Samples@ splat(float size)
    {
        float seconds = 0.18f + 0.14f * size;
        uint frames = uint(Rate * seconds);
        Samples@ s = Samples(frames);
        float wet = 0, thump = 0;
        for (uint i = 0; i < frames; i++)
        {
            float t = float(i) / float(frames), time = float(i) / Rate;
            wet += (random(-1, 1) - wet) * pass(3500 * (1 - t) + 300);
            thump += (90 - 50 * t) * Turn / Rate;
            float squelch = 0.6f + 0.4f * sin(time * Turn * 40);
            float v = wet * exp(-t * 5) * squelch * 0.9f + sin(thump) * exp(-t * 7) * 0.8f;
            s.set(i, clamp(v, -1, 1));
        }
        return s;
    }

    // The underpants let go: a deep twang that dies away.
    Samples@ twang()
    {
        uint frames = uint(Rate * 0.45f);
        Samples@ s = Samples(frames);
        float a = 0, b = 0;
        for (uint i = 0; i < frames; i++)
        {
            float t = float(i) / float(frames);
            a += (150 + 60 * exp(-t * 20)) * Turn / Rate;
            b += 2.01f * (150 + 60 * exp(-t * 20)) * Turn / Rate;
            float v = (sin(a + 2.2f * sin(b) * exp(-t * 4)) * 0.7f + random(-0.2f, 0.2f) * exp(-t * 30)) * exp(-t * 6);
            s.set(i, v);
        }
        return s;
    }

    // Elastic being stretched: a creaking squeak that rises.
    Samples@ creak()
    {
        uint frames = uint(Rate * 0.4f);
        Samples@ s = Samples(frames);
        float p = 0;
        for (uint i = 0; i < frames; i++)
        {
            float t = float(i) / float(frames), time = float(i) / Rate;
            p += (380 + 500 * t) * Turn / Rate;
            float grain = sin(time * Turn * 55) > 0.3f ? 1.0f : 0.35f;
            s.set(i, sin(p) * sin(t * 3.14159f) * grain * 0.3f);
        }
        return s;
    }

    // "Ewww!" from a toilet brush: a nasal voice sliding down, wobbling.
    Samples@ eww(float pitch)
    {
        uint frames = uint(Rate * 0.5f);
        Samples@ s = Samples(frames);
        float p = 0, low = 0, band = 0;
        for (uint i = 0; i < frames; i++)
        {
            float t = float(i) / float(frames), time = float(i) / Rate;
            p += pitch * (1.25f - 0.45f * t) * (1 + 0.04f * sin(time * Turn * 7)) / Rate;
            p -= floor(p);
            float saw = p * 2 - 1;
            // Two crude formants: "ee" going to "oo".
            low += (saw - low) * pass(900 - 500 * t);
            band += ((saw - low) - band) * pass(2600 - 1600 * t);
            float envelope = min(1.0f, time / 0.03f) * (1 - t * t);
            s.set(i, clamp((low * 0.9f + band * 0.5f) * envelope, -1, 1));
        }
        return s;
    }

    // A soft thing landing: bog roll, or cardboard folding.
    Samples@ thud(float bright, float crackle)
    {
        uint frames = uint(Rate * 0.28f);
        Samples@ s = Samples(frames);
        float n = 0, p = 0;
        for (uint i = 0; i < frames; i++)
        {
            float t = float(i) / float(frames);
            float spark = random() < crackle * 0.02f ? random(-1, 1) * 3 : 0.0f;
            n += (random(-1, 1) + spark - n) * pass(bright);
            p += (120 - 60 * t) * Turn / Rate;
            s.set(i, clamp((n * 1.4f + sin(p) * 0.5f) * exp(-t * 9), -1, 1));
        }
        return s;
    }

    // A toilet flushing: rushing water that swells and gurgles away.
    Samples@ flush()
    {
        uint frames = uint(Rate * 1.8f);
        Samples@ s = Samples(frames);
        float n = 0, m = 0;
        for (uint i = 0; i < frames; i++)
        {
            float t = float(i) / float(frames), time = float(i) / Rate;
            n += (random(-1, 1) - n) * pass(500 + 2500 * sin(t * 3.14159f));
            m += (n - m) * pass(200);
            float gurgle = t > 0.55f ? 0.5f + 0.5f * sin(time * Turn * (14 - 8 * t)) : 1.0f;
            float envelope = min(1.0f, t / 0.15f) * (1 - smooth(clamp((t - 0.5f) / 0.5f, 0, 1)));
            s.set(i, clamp((n * 0.9f + m * 1.5f) * gurgle * envelope * 0.8f, -1, 1));
        }
        return s;
    }

    // Notes in turn, as a square wave: a jingle.
    Samples@ tune(const array<float> &in notes, float each, float last, float duty = 0.5f)
    {
        float seconds = each * float(notes.length() - 1) + last;
        uint frames = uint(Rate * seconds);
        Samples@ s = Samples(frames);
        float p = 0;
        for (uint i = 0; i < frames; i++)
        {
            float time = float(i) / Rate;
            uint k = uint(time / each);
            if (k >= notes.length()) k = notes.length() - 1;
            float into = time - float(k) * each;
            float length = k + 1 == notes.length() ? last : each;
            float hertz = notes[k] * (k + 1 == notes.length() ? 1 + 0.012f * sin(time * Turn * 6) : 1.0f);
            p += hertz / Rate;
            p -= floor(p);
            float v = (p < duty ? 1.0f : -1.0f) * 0.22f * min(1.0f, into / 0.01f) * (1 - into / length);
            s.set(i, v);
        }
        return s;
    }
    // A fly's buzz, to loop: a sawtooth hum near 220 hertz, its wings beating it louder and softer, the pitch wandering
    // a little. A whole number of wobbles in its length, so that it loops without a click.
    Samples@ buzz()
    {
        uint frames = uint(Rate * 1.0f);
        Samples@ s = Samples(frames);
        float phase = 0, low = 0;
        for (uint i = 0; i < frames; i++)
        {
            float time = float(i) / Rate;
            float pitch = 220 + 18 * sin(time * Turn * 3) + 7 * sin(time * Turn * 11);
            phase = fraction(phase + pitch / Rate);
            float saw = phase * 2 - 1;
            low += (saw - low) * pass(1800);
            float beat = 0.75f + 0.25f * sin(time * Turn * 40);
            s.set(i, clamp(low * beat * 0.6f, -1, 1));
        }
        return s;
    }
}
