// What forts are made of: how heavy, slippery and bouncy each material is, how much it takes to break, what it scores,
// whether it floats, and how it looks. Sizes are in the game's units, about a pixel each.

enum Stuff { Roll, Card, Shelf, Soap, Glass, Porcelain, Sponge, Plastic, Duck, Bomb, Wood, Gold, Marble, Metal, Rock, Cloth,
             Lantern }

namespace Stuffs
{
    // Mass for each 1000 square units.
    float density(Stuff s)
    {
        switch (s)
        {
        case Roll: return 0.5f;
        case Card: return 0.3f;
        case Soap: return 0.9f;
        case Glass: return 0.7f;
        case Porcelain: return 1.6f;
        case Sponge: return 0.25f;
        case Plastic: return 0.45f;
        case Duck: return 0.3f;
        case Bomb: return 0.8f;
        case Wood: return 0.7f;
        case Gold: return 2.0f;
        case Marble: return 1.8f;
        case Rock: return 1.4f;
        case Cloth: return 0.15f;
        case Lantern: return 0.4f;
        }
        return 0.5f;
    }

    float friction(Stuff s)
    {
        switch (s)
        {
        case Soap: return 0.02f;
        case Glass: return 0.3f;
        case Porcelain: return 0.45f;
        case Marble: return 0.35f;
        case Gold: return 0.4f;
        case Metal: return 0.35f;
        case Sponge: return 0.95f;
        }
        return 0.75f;
    }

    float bounce(Stuff s)
    {
        switch (s)
        {
        case Sponge: return 0.8f;
        case Duck: return 0.6f;
        case Bomb: return 0.2f;
        case Plastic: return 0.25f;
        }
        return 0.05f;
    }

    // How much it takes, for one the size of a toilet roll; bigger ones take more. Below 0, it never breaks.
    float toughness(Stuff s)
    {
        switch (s)
        {
        case Roll: return 700;
        case Card: return 450;
        case Soap: return 900;
        case Glass: return 260;
        case Porcelain: return 1500;
        case Sponge: return -1;
        case Plastic: return 600;
        case Duck: return -1;
        case Bomb: return 220;
        case Wood: return 1100;
        case Gold: return 2400;
        case Marble: return 2100;
        case Rock: return 1700;
        case Cloth: return 300;
        case Lantern: return 400;
        }
        return -1;
    }

    // What breaking one scores.
    int points(Stuff s)
    {
        switch (s)
        {
        case Roll: return 300;
        case Card: return 250;
        case Soap: return 500;
        case Glass: return 500;
        case Porcelain: return 800;
        case Plastic: return 400;
        case Bomb: return 600;
        case Wood: return 500;
        case Gold: return 1500;
        case Marble: return 1000;
        case Rock: return 700;
        case Cloth: return 200;
        case Lantern: return 300;
        }
        return 200;
    }

    // Whether it floats on water.
    bool floats(Stuff s)
    {
        return s == Wood || s == Duck || s == Plastic || s == Sponge || s == Card || s == Cloth || s == Roll || s == Lantern;
    }

    // Shatters into shards rather than tumbling scraps.
    bool shatters(Stuff s)
    {
        return s == Glass || s == Porcelain || s == Marble || s == Rock;
    }

    // Which particles it throws when broken.
    string dust(Stuff s)
    {
        switch (s)
        {
        case Roll: return "paper";
        case Card: return "card";
        case Soap: return "bubbles";
        case Glass: return "glass";
        case Porcelain: return "chips";
        case Marble: return "chips";
        case Gold: return "sparkle";
        case Bomb: return "foam";
        case Wood: return "splinters";
        case Rock: return "dust";
        case Cloth: return "paper";
        }
        return "card";
    }

    // A colour for its scraps.
    Color scrap(Stuff s, float shade)
    {
        switch (s)
        {
        case Roll: return Color(0.96f, 0.94f, 0.88f);
        case Card: return Color(0.77f + shade, 0.6f + shade, 0.39f + shade);
        case Soap: return Color(0.98f, 0.75f + shade * 2, 0.85f);
        case Glass: return Color(0.75f, 0.92f, 1, 0.75f);
        case Porcelain: return Color(0.97f, 0.97f, 1);
        case Plastic: return Color(0.35f, 0.7f, 0.95f);
        case Wood: return Color(0.62f, 0.4f, 0.2f);
        case Gold: return Art::Gold;
        case Marble: return Color(0.93f, 0.92f, 0.9f);
        case Rock: return Color(0.55f, 0.5f, 0.52f);
        case Cloth: return Color(0.95f, 0.55f, 0.3f);
        }
        return Color(0.8f, 0.8f, 0.8f);
    }

    // The thud of one hitting something: deep for heavy, bright for light. 0 to 4: roll, card, hard, glass, squeak.
    int thud(Stuff s)
    {
        switch (s)
        {
        case Roll: return 0;
        case Cloth: return 0;
        case Sponge: return 0;
        case Card: return 1;
        case Plastic: return 1;
        case Glass: return 3;
        case Duck: return 4;
        }
        return 2;
    }

    // ------------------------------------------------------------------ looks

    array<Vec2>@ box4(float x, float y, float w, float h)
    {
        array<Vec2> p = { Vec2(x, y), Vec2(x + w, y), Vec2(x + w, y + h), Vec2(x, y + h) };
        return p;
    }

    // Draws one, centred on the origin, already turned. worn 0 to 1 as it is broken; world picks the look of a shelf.
    void draw(Canvas@ c, Stuff s, float w, float h, bool round, float worn, float shade, float time, int world, bool golden)
    {
        float x = -w * 0.5f, y = -h * 0.5f;
        if (golden)
        {
            // Turned to gold by the Golden Turd.
            if (round) { c.circle(0, 0, w * 0.5f + 2.5f, Art::Ink); c.circle(0, 0, w * 0.5f, Art::Gold); c.circle(-w * 0.15f, -w * 0.15f, w * 0.15f, Art::GoldLight); }
            else
            {
                c.rect(x - 2.5f, y - 2.5f, w + 5, h + 5, Art::Ink);
                c.gradient(x, y, w, h, Art::GoldLight, Art::GoldDark);
                c.rect(x + 3, y + 3, w - 6, h * 0.25f, Color(1, 1, 1, 0.35f));
            }
            return;
        }
        if (s == Roll)
        {
            // A toilet roll on its end: soft paper, shaded at the sides, with perforations.
            Color paper(0.97f + shade, 0.95f + shade, 0.9f + shade);
            c.roundRect(x - 2.5f, y - 2.5f, w + 5, h + 5, 8, Art::Ink);
            c.roundRect(x, y, w, h, 6, Color(0.78f, 0.76f, 0.7f));
            c.roundRect(x + 2, y + 2, w - 4, h - 4, 5, paper);
            c.rect(x + 10, y + 3, 4, h - 6, Color(1, 1, 1, 0.8f));
            c.rect(x + 2, y + 4, 6, h - 8, Color(0.88f, 0.86f, 0.8f));
            c.rect(x + w - 8, y + 4, 6, h - 8, Color(0.88f, 0.86f, 0.8f));
            for (float k = y + 12; k < y + h - 6; k += 14)
                for (float j = x + 8; j < x + w - 8; j += 6)
                    c.rect(j, k, 3, 1.5f, Color(0.8f, 0.78f, 0.72f));
            if (worn > 0.25f)
                c.polygon(Art::shape3(Vec2(x + w - 4, y + 6), Vec2(x + w + 4, y + 8 + worn * 30), Vec2(x + w - 8, y + 10 + worn * 34)), paper);
            return;
        }
        if (s == Card || s == Cloth)
        {
            Color card = s == Card ? Color(0.77f + shade, 0.6f + shade, 0.39f + shade) : Color(0.95f, 0.55f + shade, 0.3f);
            Color line = s == Card ? Color(0.68f, 0.52f, 0.33f) : Color(0.85f, 0.4f, 0.2f);
            c.rect(x - 2.5f, y - 2.5f, w + 5, h + 5, Art::Ink);
            c.rect(x, y, w, h, line);
            c.rect(x + 1.5f, y + 1.5f, w - 3, h - 3, card);
            if (w > h)
                for (float j = x + 6; j < x + w - 4; j += 7) c.line(j, y + 3, j, y + h - 3, 1, line);
            else
                for (float k = y + 6; k < y + h - 4; k += 7) c.line(x + 3, k, x + w - 3, k, 1, line);
            c.rect(x + 1.5f, y + 1.5f, w - 3, 3, Color(1, 1, 1, 0.3f));
            if (worn > 0.3f) c.line(x + w * 0.3f, y, x + w * 0.45f, y + h, 2, Color(0.45f, 0.32f, 0.18f));
            return;
        }
        if (s == Soap)
        {
            // A pastel bar, rounded, with a shine and a stamped oval.
            array<Color> tints = { Color(0.98f, 0.72f, 0.82f), Color(0.7f, 0.9f, 0.8f), Color(0.75f, 0.8f, 1), Color(1, 0.92f, 0.65f) };
            Color tint = tints[uint(clamp(int((shade + 0.04f) * 50), 0, 3))];
            float r = min(w, h) * 0.35f;
            c.roundRect(x - 2.5f, y - 2.5f, w + 5, h + 5, r + 2, Art::Ink);
            c.roundRect(x, y, w, h, r, tint);
            c.roundRect(x + 3, y + 3, w - 6, h * 0.35f, r * 0.6f, Color(1, 1, 1, 0.45f));
            c.ellipse(0, h * 0.08f, w * 0.28f, h * 0.22f, Color(0, 0, 0, 0.08f));
            if (worn > 0.4f) c.line(x + w * 0.6f, y, x + w * 0.5f, y + h, 2, Color(0, 0, 0, 0.25f));
            return;
        }
        if (s == Glass)
        {
            c.rect(x - 2, y - 2, w + 4, h + 4, Color(0.2f, 0.35f, 0.45f, 0.9f));
            c.rect(x, y, w, h, Color(0.72f, 0.92f, 1, 0.45f));
            // Shine streaks across it.
            float m = min(w, h);
            c.line(x + w * 0.2f, y + h * 0.85f, x + w * 0.2f + m * 0.6f, y + h * 0.15f, max(2.0f, m * 0.12f), Color(1, 1, 1, 0.55f));
            c.line(x + w * 0.45f, y + h * 0.85f, x + w * 0.45f + m * 0.3f, y + h * 0.5f, max(1.5f, m * 0.06f), Color(1, 1, 1, 0.4f));
            if (worn > 0.3f)
            {
                c.line(x + w * 0.6f, y + h * 0.3f, x + w * 0.8f, y + h * 0.1f, 1.2f, Color(1, 1, 1, 0.9f));
                c.line(x + w * 0.6f, y + h * 0.3f, x + w * 0.4f, y + h * 0.6f, 1.2f, Color(1, 1, 1, 0.9f));
                c.line(x + w * 0.6f, y + h * 0.3f, x + w * 0.9f, y + h * 0.5f, 1.2f, Color(1, 1, 1, 0.9f));
            }
            return;
        }
        if (s == Porcelain || s == Marble)
        {
            bool marble = s == Marble;
            c.rect(x - 2.5f, y - 2.5f, w + 5, h + 5, Art::Ink);
            c.gradient(x, y, w, h, marble ? Color(0.98f, 0.97f, 0.95f) : Color(1, 1, 1), marble ? Color(0.82f, 0.8f, 0.78f) : Color(0.82f, 0.86f, 0.92f));
            if (marble)
            {
                c.line(x + w * 0.1f, y + h * 0.3f, x + w * 0.5f, y + h * 0.5f, 1.5f, Color(0.65f, 0.62f, 0.6f, 0.6f));
                c.line(x + w * 0.5f, y + h * 0.5f, x + w * 0.85f, y + h * 0.35f, 1, Color(0.65f, 0.62f, 0.6f, 0.5f));
            }
            else
            {
                // Tiled, with a blue band like a basin's.
                if (w > 50 && h > 30) c.rect(x + 3, y + h * 0.42f, w - 6, h * 0.1f, Color(0.35f, 0.55f, 0.9f, 0.7f));
                for (float j = x + 30; j < x + w - 10; j += 30) c.line(j, y + 2, j, y + h - 2, 1, Color(0.7f, 0.75f, 0.82f));
            }
            c.rect(x + 3, y + 3, w - 6, min(6.0f, h * 0.2f), Color(1, 1, 1, 0.8f));
            if (worn > 0.35f)
            {
                c.line(x + w * 0.3f, y, x + w * 0.4f, y + h * 0.5f, 1.5f, Art::Ink);
                c.line(x + w * 0.4f, y + h * 0.5f, x + w * 0.3f, y + h, 1.5f, Art::Ink);
            }
            return;
        }
        if (s == Sponge)
        {
            c.roundRect(x - 2.5f, y - 2.5f, w + 5, h + 5, 6, Art::Ink);
            c.roundRect(x, y, w, h, 5, Color(1, 0.86f, 0.3f));
            c.rect(x, y, w, min(h * 0.28f, 12.0f), Color(0.3f, 0.65f, 0.3f));
            for (int k = 0; k < int(w * h / 260); k++)
            {
                float hx = x + 4 + fraction(float(k) * 0.618f) * (w - 8), hy = y + h * 0.3f + fraction(float(k) * 0.381f + shade) * (h * 0.65f);
                c.circle(hx, hy, 2.2f, Color(0.85f, 0.65f, 0.15f));
            }
            return;
        }
        if (s == Plastic || s == Lantern)
        {
            if (s == Lantern)
            {
                c.roundRect(x - 2.5f, y - 2.5f, w + 5, h + 5, 5, Art::Ink);
                c.roundRect(x, y, w, h, 4, Color(0.25f, 0.25f, 0.28f));
                c.roundRect(x + 3, y + 5, w - 6, h - 10, 3, Color(1, 0.85f, 0.4f));
                c.line(x + w * 0.5f, y + 5, x + w * 0.5f, y + h - 5, 1.5f, Color(0.25f, 0.25f, 0.28f));
                return;
            }
            // A shampoo bottle: a coloured body, a label, a cap.
            array<Color> tints = { Color(0.35f, 0.7f, 0.95f), Color(0.95f, 0.45f, 0.6f), Color(0.55f, 0.85f, 0.4f), Color(0.98f, 0.7f, 0.25f) };
            Color tint = tints[uint(clamp(int((shade + 0.04f) * 50), 0, 3))];
            c.roundRect(x - 2.5f, y - 2.5f, w + 5, h + 5, min(w, h) * 0.3f + 2, Art::Ink);
            c.roundRect(x, y, w, h, min(w, h) * 0.3f, tint);
            if (h > w) c.rect(x + 2, y + h * 0.35f, w - 4, h * 0.35f, Color(1, 1, 1, 0.75f));
            else c.rect(x + w * 0.3f, y + 2, w * 0.4f, h - 4, Color(1, 1, 1, 0.75f));
            c.rect(x + 3, y + 3, min(w, h) * 0.18f, max(w, h) * 0.6f * (h > w ? 1.0f : 0.3f), Color(1, 1, 1, 0.45f));
            if (worn > 0.4f) c.line(x + w * 0.2f, y + h * 0.2f, x + w * 0.6f, y + h * 0.6f, 1.5f, Art::Ink);
            return;
        }
        if (s == Duck)
        {
            float r = w * 0.5f;
            c.ellipse(0, r * 0.2f, r + 2.5f, r * 0.75f + 2.5f, Art::Ink);
            c.circle(r * 0.35f, -r * 0.45f, r * 0.55f + 2.5f, Art::Ink);
            c.ellipse(0, r * 0.2f, r, r * 0.75f, Color(1, 0.85f, 0.15f));
            c.circle(r * 0.35f, -r * 0.45f, r * 0.55f, Color(1, 0.85f, 0.15f));
            c.polygon(Art::shape3(Vec2(r * 0.8f, -r * 0.55f), Vec2(r * 1.25f, -r * 0.4f), Vec2(r * 0.8f, -r * 0.25f)), Color(1, 0.5f, 0.1f));
            c.circle(r * 0.5f, -r * 0.6f, r * 0.1f, Art::Ink);
            c.ellipse(-r * 0.3f, -r * 0.05f, r * 0.35f, r * 0.15f, Color(1, 0.95f, 0.55f));
            c.arc(-r * 0.2f, r * 0.25f, r * 0.45f, 3, 200, 330, Color(0.9f, 0.65f, 0.05f));
            return;
        }
        if (s == Bomb)
        {
            // A bath bomb: a fizzing pastel ball, glittery.
            float r = w * 0.5f;
            c.circle(0, 0, r + 2.5f, Art::Ink);
            c.circle(0, 0, r, Color(0.75f, 0.55f, 0.95f));
            c.arc(0, 0, r * 0.65f, r * 0.35f, 0, 360, Color(0.95f, 0.6f, 0.75f));
            c.circle(-r * 0.3f, -r * 0.35f, r * 0.22f, Color(1, 1, 1, 0.6f));
            for (int k = 0; k < 6; k++)
            {
                float a = float(k) * 1.05f + time;
                c.circle(cos(a) * r * 0.5f, sin(a) * r * 0.5f, 1.3f, Color(1, 1, 1, 0.9f));
            }
            // Fizz rising.
            float t = fraction(time * 1.5f);
            c.circle(r * 0.2f, -r - t * 14, 2.2f * (1 - t) + 0.5f, Color(1, 1, 1, 0.8f * (1 - t)));
            return;
        }
        if (s == Wood)
        {
            float r = min(w, h) * 0.5f;
            c.roundRect(x - 2.5f, y - 2.5f, w + 5, h + 5, r + 2, Art::Ink);
            c.roundRect(x, y, w, h, r, Color(0.6f + shade, 0.38f + shade, 0.18f));
            if (w >= h)
            {
                for (float k = y + 5; k < y + h - 3; k += 7) c.line(x + r, k, x + w - r, k + 1, 1.2f, Color(0.45f, 0.28f, 0.12f));
                c.ellipse(x + w - r * 0.9f, 0, r * 0.75f, r * 0.85f, Color(0.85f, 0.65f, 0.4f));
                c.ring(x + w - r * 0.9f, 0, r * 0.45f, 1.2f, Color(0.6f, 0.4f, 0.2f));
            }
            else
                for (float k = x + 5; k < x + w - 3; k += 7) c.line(k, y + r, k + 1, y + h - r, 1.2f, Color(0.45f, 0.28f, 0.12f));
            c.rect(x + r, y + 2, w - 2 * r, 2.5f, Color(1, 1, 1, 0.2f));
            return;
        }
        if (s == Gold)
        {
            c.rect(x - 2.5f, y - 2.5f, w + 5, h + 5, Art::Ink);
            c.gradient(x, y, w, h, Art::GoldLight, Art::GoldDark);
            c.rect(x + 3, y + 3, w - 6, h * 0.22f, Color(1, 1, 1, 0.35f));
            float glint = fraction(time * 0.4f + shade * 10);
            c.line(x + w * glint, y + 2, x + w * glint - 6, y + h - 2, 3, Color(1, 1, 1, 0.5f));
            return;
        }
        if (s == Rock)
        {
            float r = w * 0.5f;
            array<Vec2> lumps;
            for (int k = 0; k < 9; k++)
            {
                float a = float(k) * 0.698f;
                lumps.insertLast(Vec2(cos(a), sin(a)) * r * (0.86f + 0.14f * fraction(float(k) * 0.37f + shade * 7)));
            }
            Cast::trace(c, lumps, 5, Art::Ink, true);
            c.polygon(lumps, Color(0.58f, 0.54f, 0.56f));
            c.circle(-r * 0.25f, -r * 0.2f, r * 0.22f, Color(0.45f, 0.42f, 0.44f));
            c.circle(r * 0.3f, r * 0.25f, r * 0.15f, Color(0.45f, 0.42f, 0.44f));
            c.circle(-r * 0.35f, -r * 0.45f, r * 0.12f, Color(0.75f, 0.72f, 0.74f));
            return;
        }
        if (s == Metal)
        {
            c.rect(x - 2.5f, y - 2.5f, w + 5, h + 5, Art::Ink);
            c.gradient(x, y, w, h, Color(0.75f, 0.78f, 0.82f), Color(0.45f, 0.48f, 0.52f));
            for (float j = x + 8; j < x + w - 4; j += 24) c.circle(j, 0, 2.2f, Color(0.35f, 0.37f, 0.4f));
            c.rect(x + 2, y + 2, w - 4, 2.5f, Color(1, 1, 1, 0.4f));
            return;
        }
        // A shelf on the wall, on two brackets; in each world its own look.
        Color top = Color(0.96f, 0.96f, 0.94f), under = Color(0.8f, 0.8f, 0.78f);
        if (world == 2) { top = Color(0.4f, 0.55f, 0.85f); under = Color(0.25f, 0.35f, 0.6f); }
        else if (world == 3) { top = Color(0.55f, 0.36f, 0.18f); under = Color(0.38f, 0.24f, 0.1f); }
        else if (world == 4) { top = Color(0.55f, 0.5f, 0.45f); under = Color(0.38f, 0.34f, 0.3f); }
        else if (world == 5) { top = Color(0.72f, 0.76f, 0.82f); under = Color(0.45f, 0.5f, 0.56f); }
        else if (world == 6) { top = Color(0.95f, 0.92f, 0.86f); under = Art::GoldDark; }
        c.rect(x - 2.5f, y - 2.5f, w + 5, h + 5, Art::Ink);
        c.rect(x, y, w, h, top);
        c.rect(x, y + h - 4, w, 4, under);
        if (w > 60 && h < 40)
        {
            c.polygon(Art::shape3(Vec2(x + 18, y + h), Vec2(x + 30, y + h), Vec2(x + 18, y + h + 30)), Color(0.6f, 0.6f, 0.62f));
            c.polygon(Art::shape3(Vec2(x + w - 30, y + h), Vec2(x + w - 18, y + h), Vec2(x + w - 18, y + h + 30)), Color(0.6f, 0.6f, 0.62f));
        }
    }
}
