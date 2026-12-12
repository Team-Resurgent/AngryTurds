// Angry Turds' sounds: those made ahead of time by tools/make_sounds.py, in shared/sounds, and the little jingles,
// made from numbers as a screen opens. Each jingle is a Samples at 48000 a second, one channel.

namespace Noises
{
    const float Rate = 48000;
    const float Turn = 6.2831853f;

    // A sound from shared/sounds, by its name without .wav.
    Samples@ file(const string &in name)
    {
        return Assets::samples("shared:sounds/" + name + ".wav");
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
}
