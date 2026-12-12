// The game's look, shared by its screens: bubble lettering, the turds and their faces, a Scrubbie, sunbursts, sparkles,
// arcade panels and a vignette. Everything has a thick dark outline and a highlight from the top left: one light, one ink.

#include "shared:letters.as"
#include "shared:cast.as"

// Every turd, in the order they are met. Kernel, Drop and Pellet are the pieces Corny, Runny Ronnie and the Rabbit
// Droppings break into.
enum Kind { BigBrown, Nuggets, Nugget, Skidmark, BeanBomb, Sticky, Floater, Corny, Kernel, MegaDump, Runny, Drop, Rabbit,
            Pellet, Boomerang, Golden }

namespace Art
{
    // The palette.
    const Color Ink(0.16f, 0.08f, 0.04f);             // every outline
    const Color Poo(0.5f, 0.3f, 0.13f), PooDark(0.33f, 0.19f, 0.08f), PooLight(0.68f, 0.45f, 0.22f);
    const Color Gold(1, 0.8f, 0.18f), GoldLight(1, 0.95f, 0.6f), GoldDark(0.62f, 0.4f, 0.04f);
    const Color Plunger(0.9f, 0.16f, 0.16f), PlungerLight(1, 0.5f, 0.45f);
    const Color Cream(1, 0.97f, 0.88f), Tile(0.76f, 0.9f, 0.93f), TileDark(0.5f, 0.72f, 0.78f), Grime(0.55f, 0.75f, 0.2f);

    // ------------------------------------------------------------------ lettering

    class Glyph
    {
        float width;
        array<array<Vec2>@> strokes;
        array<array<bool>@> round;
    }

    array<Glyph@> glyphs(128);
    bool lettersRead = false;

    void readLetters()
    {
        lettersRead = true;
        for (uint i = 0; i < Letters::Glyphs.length(); i++)
        {
            string line = Letters::Glyphs[i];
            int equals = line.findFirst("=", 1);
            int colon = line.findFirst(":", equals);
            Glyph g;
            g.width = parseFloat(line.substr(equals + 1, colon - equals - 1));
            array<string>@ parts = line.substr(colon + 1).split("|");
            for (uint k = 0; k < parts.length(); k++)
            {
                array<string>@ points = parts[k].split(" ");
                array<Vec2> stroke;
                array<bool> round;
                for (uint p = 0; p < points.length(); p++)
                {
                    string q = points[p];
                    bool r = q.findLast("*") >= 0;
                    if (r) q = q.substr(0, q.length() - 1);
                    array<string>@ xy = q.split(",");
                    if (xy.length() != 2) continue;
                    stroke.insertLast(Vec2(parseFloat(xy[0]), parseFloat(xy[1])));
                    round.insertLast(r);
                }
                g.strokes.insertLast(stroke);
                g.round.insertLast(round);
            }
            uint code = line[0];
            if (code < 128) @glyphs[code] = g;
        }
    }

    Glyph@ glyph(const string &in ch)
    {
        if (!lettersRead) readLetters();
        if (ch.length() == 0 || ch[0] >= 128) return null;
        return glyphs[ch[0]];
    }

    // How far along a letter goes before the next, in grid units: they overlap a little, as bubble letters do.
    float advance(const string &in ch)
    {
        if (ch == " ") return 4.2f;
        Glyph@ g = glyph(ch);
        return g is null ? 4.0f : g.width - 0.55f;
    }

    // How wide text is, its letters `size` pixels high.
    float lettersWidth(const string &in text, float size)
    {
        float w = 0;
        for (uint i = 0; i < text.length(); i++) w += advance(text.substr(i, 1));
        return (w + 0.55f) * size / 10;
    }

    // One layer of a glyph: its strokes this thick, round where they should be.
    void strokes(Canvas@ c, Glyph@ g, float thick, const Color &in color, const Vec2 &in by)
    {
        for (uint k = 0; k < g.strokes.length(); k++)
        {
            array<Vec2>@ s = g.strokes[k];
            if (s.length() > 1)
            {
                if (by.x != 0 || by.y != 0)
                {
                    array<Vec2> moved = s;
                    for (uint p = 0; p < moved.length(); p++) moved[p] += by;
                    c.polyline(moved, thick, color);
                }
                else
                    c.polyline(s, thick, color);
            }
            for (uint p = 0; p < s.length(); p++)
                if (g.round[k][p]) c.circle(s[p].x + by.x, s[p].y + by.y, thick * 0.5f, color);
        }
    }

    // Bubble letters `size` pixels high from their top at x, y: a drop shadow, a thick outline, the fill and a shine.
    // bounce makes each letter bob in turn, as time goes; wobble turns them a little as they do.
    void letters(Canvas@ c, const string &in text, float x, float y, float size, const Color &in fill, const Color &in light,
                 const Color &in edge = Ink, Align align = AlignLeft, float bounce = 0, float time = 0, float wobble = 0)
    {
        float unit = size / 10;
        float w = lettersWidth(text, size);
        float left = align == AlignCenter ? x - w * 0.5f : align == AlignRight ? x - w : x;
        array<Vec2> places;
        array<float> turns;
        array<Glyph@> drawn;
        float along = 0;
        for (uint i = 0; i < text.length(); i++)
        {
            string ch = text.substr(i, 1);
            Glyph@ g = glyph(ch);
            if (g !is null)
            {
                float phase = time * 5 - float(i) * 0.55f;
                places.insertLast(Vec2(left + along * unit, y - abs(sin(phase)) * bounce * unit));
                turns.insertLast(sin(phase) * wobble);
                drawn.insertLast(g);
            }
            along += advance(ch);
        }
        Color shadow(edge.r * 0.5f, edge.g * 0.5f, edge.b * 0.5f, 0.45f * edge.a);
        for (int layer = 0; layer < 4; layer++)
            for (uint i = 0; i < drawn.length(); i++)
            {
                c.push();
                c.translate(places[i].x, places[i].y);
                c.scale(unit, unit);
                // Turned about the middle of the letter.
                c.translate(drawn[i].width * 0.4f, 5);
                c.rotate(turns[i]);
                c.translate(-drawn[i].width * 0.4f, -5);
                if (layer == 0) strokes(c, drawn[i], Letters::Stroke + 2.3f, shadow, Vec2(0.45f, 0.95f));
                else if (layer == 1) strokes(c, drawn[i], Letters::Stroke + 2.0f, edge, Vec2());
                else if (layer == 2) strokes(c, drawn[i], Letters::Stroke, fill, Vec2());
                else if (layer == 3) strokes(c, drawn[i], Letters::Stroke * 0.3f, Color(light.r, light.g, light.b, light.a * 0.8f), Vec2(-0.25f, -0.62f));
                c.pop();
            }
    }

    // Pixel text with a dark outline all round, as an arcade's is.
    void pixels(Canvas@ c, Font@ font, const string &in text, float x, float y, const Color &in color, Align align = AlignLeft, float edge = 2)
    {
        Color dark(0.05f, 0.03f, 0.02f, color.a);
        for (int dx = -1; dx <= 1; dx++)
            for (int dy = -1; dy <= 2; dy++)
                if (dx != 0 || dy != 0) c.text(font, text, x + float(dx) * edge, y + float(dy) * edge, dark, align);
        c.text(font, text, x, y, color, align);
    }

    // ------------------------------------------------------------------ shapes

    array<Vec2>@ star(float x, float y, float outer, float inner, int points, float turn)
    {
        array<Vec2> p;
        for (int i = 0; i < points * 2; i++)
        {
            float a = (turn + float(i) * 180 / float(points) - 90) * 3.14159f / 180;
            float r = i % 2 == 0 ? outer : inner;
            p.insertLast(Vec2(x + cos(a) * r, y + sin(a) * r));
        }
        return p;
    }

    // A four-pointed twinkle.
    void sparkle(Canvas@ c, float x, float y, float size, const Color &in color)
    {
        if (size <= 0.5f) return;
        c.polygon(star(x, y, size, size * 0.28f, 4, 0), color);
        c.circle(x, y, size * 0.22f, Color(1, 1, 1, color.a));
    }

    // Rays from a middle, turning: behind a logo, a prize, a win.
    void sunburst(Canvas@ c, float x, float y, float radius, int rays, float turn, const Color &in a, const Color &in b)
    {
        c.circle(x, y, radius, b);
        for (int i = 0; i < rays; i++)
        {
            float a0 = (turn + float(i) * 360 / float(rays)) * 3.14159f / 180;
            float a1 = a0 + 180 / float(rays) * 3.14159f / 180;
            array<Vec2> wedge = { Vec2(x, y), Vec2(x + cos(a0) * radius, y + sin(a0) * radius), Vec2(x + cos(a1) * radius, y + sin(a1) * radius) };
            c.polygon(wedge, a);
        }
    }

    // Darker toward the edges, drawn over everything: it pulls the eye to the middle.
    void vignette(Canvas@ c, float strength)
    {
        Color clear(0.05f, 0.03f, 0.08f, 0), dark(0.05f, 0.03f, 0.08f, strength);
        c.gradient(0, 0, 1280, 140, dark, clear);
        c.gradient(0, 580, 1280, 140, clear, dark);
        c.push();
        c.translate(0, 720);
        c.rotate(-90);
        c.gradient(0, 0, 720, 180, dark, clear);
        c.gradient(0, 1100, 720, 180, clear, dark);
        c.pop();
    }

    // An arcade panel: an outline, a bevelled face with a darker band, and a bolt in each corner.
    void panel(Canvas@ c, float x, float y, float w, float h, const Color &in face, const Color &in rim)
    {
        c.roundRect(x + 6, y + 10, w, h, 26, Color(0, 0, 0, 0.35f));
        c.roundRect(x - 4, y - 4, w + 8, h + 8, 28, Ink);
        c.roundRect(x, y, w, h, 24, rim);
        c.roundRect(x + 10, y + 10, w - 20, h - 20, 18, face);
        c.gradient(x + 18, y + 14, w - 36, h * 0.35f, Color(1, 1, 1, 0.14f), Color(1, 1, 1, 0));
        for (int i = 0; i < 4; i++)
        {
            float bx = i % 2 == 0 ? x + 16 : x + w - 16, by = i < 2 ? y + 16 : y + h - 16;
            c.circle(bx, by, 6, Ink);
            c.circle(bx, by, 4.5f, Color(0.85f, 0.82f, 0.75f));
            c.line(bx - 3, by - 3, bx + 3, by + 3, 1.5f, Color(0.45f, 0.42f, 0.38f));
        }
    }

    // ------------------------------------------------------------------ characters

    // A turd: a swirl with a tip, angry eyebrows and big eyes. mood is 0 calm, 1 yelling, past 1 straining, -1 dazed;
    // it looks along `look`. time turns a dazed one's eyes.
    void turd(Canvas@ c, const Vec2 &in at, float rotation, float r, Kind kind, float mood, const Vec2 &in look, float time)
    {
        Color dark = PooDark, body = Poo, light = PooLight;
        c.push();
        c.translate(at.x, at.y);
        c.rotate(rotation);
        if (kind == Nuggets)
        {
            // Three round pellets, holding hands.
            c.circle(-r * 0.6f, r * 0.25f, r * 0.55f + 2.5f, Ink);
            c.circle(r * 0.6f, r * 0.25f, r * 0.55f + 2.5f, Ink);
            c.circle(0, -r * 0.3f, r * 0.6f + 2.5f, Ink);
            c.circle(-r * 0.6f, r * 0.25f, r * 0.55f, body);
            c.circle(r * 0.6f, r * 0.25f, r * 0.55f, body);
            c.circle(0, -r * 0.3f, r * 0.6f, body);
            c.circle(-r * 0.2f, -r * 0.55f, r * 0.14f, light);
            face(c, Vec2(0, -r * 0.3f), r * 0.6f, mood, look, rotation, time);
            face(c, Vec2(-r * 0.6f, r * 0.25f), r * 0.45f, mood, look, rotation, time);
            face(c, Vec2(r * 0.6f, r * 0.25f), r * 0.45f, mood, look, rotation, time);
            c.pop();
            return;
        }
        if (kind == Nugget)
        {
            c.circle(0, 0, r + 2.5f, Ink);
            c.circle(0, 0, r, body);
            c.circle(-r * 0.3f, -r * 0.35f, r * 0.25f, light);
            face(c, Vec2(0, 0), r, mood, look, rotation, time);
            c.pop();
            return;
        }
        if (kind != BigBrown && Cast::turd(c, r, kind, mood, look, rotation, time))
        {
            c.pop();
            return;
        }
        // The swirl, from the bottom up, outlined; each tier shaded underneath.
        float e = max(2.5f, r * 0.08f);
        c.ellipse(0, r * 0.45f, r * 1.08f + e, r * 0.5f + e, Ink);
        c.ellipse(0, -r * 0.05f, r * 0.84f + e, r * 0.42f + e, Ink);
        c.ellipse(0, -r * 0.48f, r * 0.58f + e, r * 0.33f + e, Ink);
        c.polygon(shape3(Vec2(-r * 0.3f - e * 0.5f, -r * 0.6f), Vec2(r * 0.3f + e * 0.5f, -r * 0.6f), Vec2(r * 0.18f, -r * 1.12f - e)), Ink);
        c.ellipse(0, r * 0.45f, r * 1.08f, r * 0.5f, dark);
        c.ellipse(0, r * 0.4f, r * 1.02f, r * 0.43f, body);
        c.ellipse(0, -r * 0.05f, r * 0.84f, r * 0.42f, dark);
        c.ellipse(0, -r * 0.1f, r * 0.79f, r * 0.36f, body);
        c.ellipse(0, -r * 0.48f, r * 0.58f, r * 0.33f, dark);
        c.ellipse(0, -r * 0.52f, r * 0.54f, r * 0.28f, body);
        c.polygon(shape3(Vec2(-r * 0.26f, -r * 0.62f), Vec2(r * 0.26f, -r * 0.62f), Vec2(r * 0.17f, -r * 1.06f)), body);
        c.arc(0, r * 0.45f, r * 0.98f, max(2.0f, r * 0.07f), 200, 250, light);
        c.arc(0, -r * 0.05f, r * 0.74f, max(2.0f, r * 0.06f), 205, 250, light);
        c.ellipse(-r * 0.32f, -r * 0.58f, r * 0.15f, r * 0.08f, Color(1, 0.9f, 0.75f, 0.8f));
        face(c, Vec2(0, r * 0.05f), r * 0.85f, mood, look, rotation, time);
        c.pop();
    }

    array<Vec2>@ shape3(const Vec2 &in a, const Vec2 &in b, const Vec2 &in c)
    {
        array<Vec2> p = { a, b, c };
        return p;
    }

    void face(Canvas@ c, const Vec2 &in at, float r, float mood, const Vec2 &in look, float rotation, float time)
    {
        Vec2 eye = look.lengthSquared() > 1 ? look.normalized().rotated(-rotation) * r * 0.08f : Vec2();
        float s = r * 0.3f;
        for (int side = -1; side <= 1; side += 2)
        {
            Vec2 e = at + Vec2(float(side) * r * 0.36f, -r * 0.1f);
            c.circle(e.x, e.y, s + max(1.5f, r * 0.04f), Ink);
            c.circle(e.x, e.y, s, White);
            if (mood < 0)
                c.arc(e.x, e.y, s * 0.55f, max(1.5f, s * 0.15f), time * 400, time * 400 + 270, Black);    // dazed: spirals
            else
            {
                c.circle(e.x + eye.x, e.y + eye.y, s * 0.48f, Black);
                c.circle(e.x + eye.x - s * 0.15f, e.y + eye.y - s * 0.18f, s * 0.15f, White);
            }
            // Cross eyebrows, crosser when yelling.
            float tilt = 0.25f + 0.25f * clamp(mood, 0, 1.4f);
            c.line(e.x - float(side) * s * 1.1f, e.y - s * (1.15f + tilt), e.x + float(side) * s * 0.9f, e.y - s * (1.15f - tilt), r * 0.14f, Ink);
        }
        Vec2 m = at + Vec2(0, r * 0.42f);
        if (mood > 1)
        {
            // Gritted teeth, wider the harder it strains.
            float w = r * (0.24f + 0.12f * (mood - 1)), h = r * 0.14f;
            c.roundRect(m.x - w, m.y - h, w * 2, h * 2, h * 0.6f, Ink);
            c.rect(m.x - w * 0.85f, m.y - h * 0.7f, w * 1.7f, h * 1.4f, White);
            c.line(m.x - w * 0.85f, m.y, m.x + w * 0.85f, m.y, 1, Color(0.6f, 0.6f, 0.6f));
            for (int k = -1; k <= 1; k++) c.line(m.x + float(k) * w * 0.4f, m.y - h * 0.7f, m.x + float(k) * w * 0.4f, m.y + h * 0.7f, 1, Color(0.6f, 0.6f, 0.6f));
        }
        else if (mood > 0.3f)
        {
            // Yelling: a mouth with a tongue.
            float h = r * 0.12f + r * 0.1f * mood;
            c.ellipse(m.x, m.y, r * 0.2f, h, Color(0.3f, 0.04f, 0.04f));
            c.ellipse(m.x, m.y + h * 0.5f, r * 0.12f, h * 0.4f, Color(0.95f, 0.4f, 0.45f));
        }
        else if (mood >= 0)
        {
            // A grin.
            c.arc(m.x, m.y - r * 0.12f, r * 0.24f, r * 0.08f, 20, 160, Ink);
        }
        else
            c.line(m.x - r * 0.2f, m.y, m.x + r * 0.2f, m.y + r * 0.04f, r * 0.08f, Ink);
    }

    // A golden turd: the prize.
    void gold(Canvas@ c, float r)
    {
        c.ellipse(0, r * 0.45f, r * 1.08f + 3, r * 0.5f + 3, Ink);
        c.ellipse(0, -r * 0.05f, r * 0.84f + 3, r * 0.42f + 3, Ink);
        c.ellipse(0, -r * 0.48f, r * 0.58f + 3, r * 0.33f + 3, Ink);
        c.polygon(shape3(Vec2(-r * 0.3f, -r * 0.6f), Vec2(r * 0.3f, -r * 0.6f), Vec2(r * 0.17f, -r * 1.1f)), Ink);
        c.ellipse(0, r * 0.45f, r * 1.08f, r * 0.5f, GoldDark);
        c.ellipse(0, r * 0.4f, r * 1.02f, r * 0.43f, Gold);
        c.ellipse(0, -r * 0.05f, r * 0.84f, r * 0.42f, GoldDark);
        c.ellipse(0, -r * 0.1f, r * 0.79f, r * 0.36f, Gold);
        c.ellipse(0, -r * 0.48f, r * 0.58f, r * 0.33f, GoldDark);
        c.ellipse(0, -r * 0.52f, r * 0.54f, r * 0.28f, Gold);
        c.polygon(shape3(Vec2(-r * 0.26f, -r * 0.62f), Vec2(r * 0.26f, -r * 0.62f), Vec2(r * 0.17f, -r * 1.06f)), Gold);
        c.ellipse(-r * 0.35f, -r * 0.55f, r * 0.2f, r * 0.1f, GoldLight);
        c.ellipse(-r * 0.5f, r * 0.35f, r * 0.25f, r * 0.1f, GoldLight);
    }

    // A Scrubbie, the toilet brush that guards the bog roll: bristles, a smirk, a blue handle.
    void scrubbie(Canvas@ c, const Vec2 &in at, float r, float rotation, float fear, const Vec2 &in look, float time)
    {
        c.push();
        c.translate(at.x, at.y);
        c.rotate(rotation);
        c.line(0, -r * 0.6f, r * 0.5f, -r * 2.3f, 11, Ink);
        c.line(0, -r * 0.6f, r * 0.5f, -r * 2.3f, 7, Color(0.2f, 0.45f, 0.85f));
        c.circle(r * 0.52f, -r * 2.35f, 8, Ink);
        c.circle(r * 0.52f, -r * 2.35f, 6, Color(0.3f, 0.55f, 0.95f));
        for (int k = 0; k < 28; k++)
        {
            float a = float(k) * 360 / 28 * 3.14159f / 180;
            float wig = sin(time * 9 + float(k)) * 1.5f;
            c.line(cos(a) * r * 0.6f, sin(a) * r * 0.6f, cos(a) * (r + 4 + wig), sin(a) * (r + 4 + wig), 3.5f, Color(0.55f, 0.72f, 0.84f));
        }
        c.circle(0, 0, r * 0.88f, Ink);
        c.circle(0, 0, r * 0.82f, Color(0.88f, 0.96f, 1));
        Vec2 eye = look.lengthSquared() > 1 ? look.normalized() * 2.5f : Vec2();
        for (int side = -1; side <= 1; side += 2)
        {
            float ex = float(side) * r * 0.32f, ey = -r * 0.15f;
            c.circle(ex, ey, r * 0.26f, Ink);
            c.circle(ex, ey, r * 0.22f, White);
            c.circle(ex + eye.x, ey + eye.y, r * 0.11f, Black);
            float lid = fear > 0.2f ? 0.0f : 0.45f;
            if (lid > 0) c.rect(ex - r * 0.24f, ey - r * 0.24f, r * 0.48f, r * 0.24f * lid * 2, Color(0.7f, 0.85f, 0.95f));
        }
        if (fear > 0.2f) c.ellipse(0, r * 0.35f, r * 0.12f, r * 0.16f, Ink);
        else c.arc(r * 0.05f, r * 0.18f, r * 0.26f, 3, 30, 150, Ink);
        c.pop();
    }
}
