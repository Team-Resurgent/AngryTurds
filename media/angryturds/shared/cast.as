// The rest of the cast: every turd after the first two, the whole Sanitation Squad and its bosses. In the same style as
// art.as: a thick ink outline, one light from the top left, big eyes.

namespace Cast
{
    // ------------------------------------------------------------------ helpers

    array<Vec2>@ quad(const Vec2 &in a, const Vec2 &in b, const Vec2 &in c, const Vec2 &in d)
    {
        array<Vec2> p = { a, b, c, d };
        return p;
    }

    // The classic three-tier swirl in any colours, without a face: tiers shaded underneath, a tip, a shine.
    void swirl(Canvas@ c, float r, const Color &in dark, const Color &in body, const Color &in light)
    {
        float e = max(2.5f, r * 0.08f);
        c.ellipse(0, r * 0.45f, r * 1.08f + e, r * 0.5f + e, Art::Ink);
        c.ellipse(0, -r * 0.05f, r * 0.84f + e, r * 0.42f + e, Art::Ink);
        c.ellipse(0, -r * 0.48f, r * 0.58f + e, r * 0.33f + e, Art::Ink);
        c.polygon(Art::shape3(Vec2(-r * 0.3f - e * 0.5f, -r * 0.6f), Vec2(r * 0.3f + e * 0.5f, -r * 0.6f), Vec2(r * 0.18f, -r * 1.12f - e)), Art::Ink);
        c.ellipse(0, r * 0.45f, r * 1.08f, r * 0.5f, dark);
        c.ellipse(0, r * 0.4f, r * 1.02f, r * 0.43f, body);
        c.ellipse(0, -r * 0.05f, r * 0.84f, r * 0.42f, dark);
        c.ellipse(0, -r * 0.1f, r * 0.79f, r * 0.36f, body);
        c.ellipse(0, -r * 0.48f, r * 0.58f, r * 0.33f, dark);
        c.ellipse(0, -r * 0.52f, r * 0.54f, r * 0.28f, body);
        c.polygon(Art::shape3(Vec2(-r * 0.26f, -r * 0.62f), Vec2(r * 0.26f, -r * 0.62f), Vec2(r * 0.17f, -r * 1.06f)), body);
        c.arc(0, r * 0.45f, r * 0.98f, max(2.0f, r * 0.07f), 200, 250, light);
        c.arc(0, -r * 0.05f, r * 0.74f, max(2.0f, r * 0.06f), 205, 250, light);
        c.ellipse(-r * 0.32f, -r * 0.58f, r * 0.15f, r * 0.08f, Color(1, 0.95f, 0.85f, 0.8f));
    }

    // A line through points, joined back to the first if closed.
    void trace(Canvas@ c, const array<Vec2> &in points, float thick, const Color &in color, bool closed)
    {
        if (!closed) { c.polyline(points, thick, color); return; }
        array<Vec2> round = points;
        round.insertLast(points[0]);
        if (points.length() > 1) round.insertLast(points[1]);
        c.polyline(round, thick, color);
    }

    // A round blob with an outline and a shine.
    void blob(Canvas@ c, float x, float y, float rx, float ry, const Color &in body, const Color &in light)
    {
        float e = max(2.0f, min(rx, ry) * 0.12f);
        c.ellipse(x, y, rx + e, ry + e, Art::Ink);
        c.ellipse(x, y, rx, ry, body);
        c.ellipse(x - rx * 0.32f, y - ry * 0.4f, rx * 0.28f, ry * 0.18f, light);
    }

    // ------------------------------------------------------------------ turds

    // Draws any turd after the Nuggets, at the origin, already turned. Returns false for one it doesn't know.
    bool turd(Canvas@ c, float r, Kind kind, float mood, const Vec2 &in look, float rotation, float time)
    {
        if (kind == Skidmark)
        {
            // A long low streak with racing goggles and a scarf.
            c.roundRect(-r * 1.35f - 3, -r * 0.5f - 3, r * 2.7f + 6, r + 6, r * 0.5f + 3, Art::Ink);
            c.roundRect(-r * 1.35f, -r * 0.5f, r * 2.7f, r, r * 0.5f, Art::PooDark);
            c.roundRect(-r * 1.3f, -r * 0.5f, r * 2.55f, r * 0.8f, r * 0.4f, Art::Poo);
            c.roundRect(-r * 0.9f, -r * 0.42f, r * 1.4f, r * 0.14f, r * 0.07f, Art::PooLight);
            // Speed lines behind.
            for (int k = 0; k < 3; k++)
                c.line(-r * 1.6f - float(k) * 4, -r * 0.2f + float(k) * r * 0.25f, -r * 2.2f - float(k) * 6, -r * 0.2f + float(k) * r * 0.25f, 2, Color(1, 1, 1, 0.5f));
            // Scarf flying.
            float flap = sin(time * 18) * r * 0.12f;
            c.polygon(quad(Vec2(-r * 0.2f, -r * 0.05f), Vec2(-r * 1.5f, -r * 0.35f + flap), Vec2(-r * 1.45f, r * 0.05f + flap), Vec2(-r * 0.2f, r * 0.2f)), Art::Plunger);
            Art::face(c, Vec2(r * 0.55f, -r * 0.05f), r * 0.8f, mood, look, rotation, time);
            // Goggles over the eyes.
            c.line(r * 0.05f, -r * 0.2f, r * 1.05f, -r * 0.2f, r * 0.12f, Art::Ink);
            for (int side = -1; side <= 1; side += 2)
                c.ring(r * 0.55f + float(side) * r * 0.29f, -r * 0.13f, r * 0.27f, r * 0.08f, Color(0.95f, 0.75f, 0.2f));
            return true;
        }
        if (kind == BeanBomb)
        {
            // Fat and green-tinged, cheeks puffed out, a fuse of a tip.
            swirl(c, r, Color(0.32f, 0.34f, 0.1f), Color(0.5f, 0.52f, 0.18f), Color(0.72f, 0.78f, 0.36f));
            for (int side = -1; side <= 1; side += 2)
                c.circle(float(side) * r * 0.62f, r * 0.42f, r * 0.2f, Color(0.95f, 0.55f, 0.45f, 0.75f));
            Art::face(c, Vec2(0, r * 0.05f), r * 0.85f, mood, look, rotation, time);
            // Bubbles of gas rising off it.
            for (int k = 0; k < 3; k++)
            {
                float t = fraction(time * 0.7f + float(k) / 3);
                c.circle(r * (0.3f - 0.3f * float(k)), -r * 1.1f - t * r * 0.8f, r * 0.08f * (1 - t) + 1, Color(0.6f, 0.85f, 0.25f, 1 - t));
            }
            return true;
        }
        if (kind == Sticky)
        {
            // Shiny and sloppy: drips hanging off, a glossy shine, its tongue out.
            swirl(c, r, Color(0.36f, 0.18f, 0.06f), Color(0.56f, 0.3f, 0.1f), Color(0.95f, 0.75f, 0.45f));
            for (int k = 0; k < 3; k++)
            {
                float x = r * (-0.6f + 0.6f * float(k));
                float drip = r * (0.25f + 0.15f * sin(time * 2 + float(k) * 2));
                c.line(x, r * 0.7f, x, r * 0.7f + drip, r * 0.18f + 2, Art::Ink);
                c.line(x, r * 0.7f, x, r * 0.7f + drip, r * 0.18f, Color(0.56f, 0.3f, 0.1f));
                c.circle(x, r * 0.7f + drip, r * 0.13f, Color(0.56f, 0.3f, 0.1f));
            }
            c.ellipse(r * 0.4f, -r * 0.2f, r * 0.12f, r * 0.3f, Color(1, 1, 1, 0.55f));
            Art::face(c, Vec2(0, r * 0.05f), r * 0.85f, min(mood, 0.0f), look, rotation, time);
            c.ellipse(r * 0.1f, r * 0.55f, r * 0.14f, r * 0.2f, Art::Ink);
            c.ellipse(r * 0.1f, r * 0.57f, r * 0.11f, r * 0.17f, Color(0.95f, 0.4f, 0.45f));
            return true;
        }
        if (kind == Floater)
        {
            // Pale and smug, in a red and white lifebuoy.
            swirl(c, r, Color(0.62f, 0.48f, 0.3f), Color(0.82f, 0.68f, 0.46f), Color(1, 0.92f, 0.75f));
            Art::face(c, Vec2(0, r * 0.05f), r * 0.85f, min(mood, 0.25f), look, rotation, time);
            c.ellipse(0, r * 0.45f, r * 1.25f + 3, r * 0.32f + 3, Art::Ink);
            c.ellipse(0, r * 0.45f, r * 1.25f, r * 0.32f, Color(0.95f, 0.95f, 0.95f));
            for (int k = 0; k < 4; k++)
            {
                float x = -r * 1.0f + float(k) * r * 0.66f;
                c.rect(x, r * 0.17f, r * 0.26f, r * 0.56f, Art::Plunger);
            }
            c.ellipse(0, r * 0.38f, r * 0.95f, r * 0.08f, Color(1, 1, 1, 0.6f));
            return true;
        }
        if (kind == Corny)
        {
            // Studded with sweetcorn.
            swirl(c, r, Art::PooDark, Art::Poo, Art::PooLight);
            for (int k = 0; k < 9; k++)
            {
                float a = float(k) * 2.4f;
                float x = cos(a) * r * (0.35f + 0.08f * float(k % 3)) * 1.6f, y = r * (0.55f - float(k) * 0.14f);
                if (abs(x) > r * (1.0f - float(k) * 0.07f)) x *= 0.6f;
                c.roundRect(x - r * 0.1f - 1, y - r * 0.08f - 1, r * 0.2f + 2, r * 0.16f + 2, r * 0.05f, Art::Ink);
                c.roundRect(x - r * 0.1f, y - r * 0.08f, r * 0.2f, r * 0.16f, r * 0.05f, Color(1, 0.85f, 0.25f));
            }
            Art::face(c, Vec2(0, r * 0.05f), r * 0.85f, mood, look, rotation, time);
            return true;
        }
        if (kind == Kernel)
        {
            c.roundRect(-r - 2, -r * 0.75f - 2, r * 2 + 4, r * 1.5f + 4, r * 0.5f, Art::Ink);
            c.roundRect(-r, -r * 0.75f, r * 2, r * 1.5f, r * 0.45f, Color(1, 0.82f, 0.2f));
            c.ellipse(-r * 0.3f, -r * 0.3f, r * 0.35f, r * 0.2f, Color(1, 0.97f, 0.7f));
            return true;
        }
        if (kind == MegaDump)
        {
            // Huge and dark, out of breath, sweating.
            swirl(c, r, Color(0.25f, 0.14f, 0.05f), Color(0.42f, 0.24f, 0.1f), Color(0.6f, 0.4f, 0.2f));
            Art::face(c, Vec2(0, r * 0.05f), r * 0.85f, max(mood, 1.2f), look, rotation, time);
            for (int k = 0; k < 2; k++)
            {
                float drip = fraction(time * 0.8f + float(k) * 0.5f);
                Vec2 d = Vec2(r * (k == 0 ? -0.75f : 0.8f), -r * 0.4f + drip * r * 0.5f);
                c.circle(d.x, d.y, r * 0.07f + 1, Color(0.6f, 0.85f, 1, 1 - drip));
            }
            return true;
        }
        if (kind == Runny)
        {
            // A puddle with eyes, wobbling.
            float w = 1 + 0.06f * sin(time * 9);
            c.ellipse(0, r * 0.2f, r * 1.25f * w + 3, r * 0.6f / w + 3, Art::Ink);
            c.ellipse(0, r * 0.2f, r * 1.25f * w, r * 0.6f / w, Color(0.45f, 0.26f, 0.1f));
            c.ellipse(-r * 0.3f, r * 0.05f, r * 0.8f * w, r * 0.35f / w, Color(0.58f, 0.36f, 0.15f));
            c.ellipse(-r * 0.6f, -r * 0.08f, r * 0.25f, r * 0.08f, Color(0.95f, 0.8f, 0.6f, 0.8f));
            Art::face(c, Vec2(0, -r * 0.05f), r * 0.7f, mood, look, rotation, time);
            return true;
        }
        if (kind == Drop)
        {
            c.circle(0, 0, r + 1.5f, Art::Ink);
            c.circle(0, 0, r, Color(0.5f, 0.3f, 0.12f));
            c.circle(-r * 0.3f, -r * 0.3f, r * 0.3f, Color(0.75f, 0.5f, 0.25f));
            return true;
        }
        if (kind == Rabbit)
        {
            // A heap of little raisins, all excited.
            for (int k = 0; k < 7; k++)
            {
                float a = float(k) * 0.9f;
                Vec2 p = k == 0 ? Vec2() : Vec2(cos(a), sin(a)) * r * 0.62f;
                blob(c, p.x, p.y, r * 0.36f, r * 0.33f, Color(0.32f, 0.17f, 0.08f), Color(0.55f, 0.35f, 0.2f));
            }
            Art::face(c, Vec2(0, -r * 0.05f), r * 0.6f, mood, look, rotation, time);
            return true;
        }
        if (kind == Pellet)
        {
            blob(c, 0, 0, r, r * 0.9f, Color(0.32f, 0.17f, 0.08f), Color(0.55f, 0.35f, 0.2f));
            Art::face(c, Vec2(0, 0), r * 0.9f, mood, look, rotation, time);
            return true;
        }
        if (kind == Boomerang)
        {
            // A curved one in a bandana.
            array<Vec2> outer, inner;
            for (int k = 0; k <= 12; k++)
            {
                float a = (200 + float(k) * 140 / 12) * 3.14159f / 180;
                outer.insertLast(Vec2(cos(a) * r * 1.3f, sin(a) * r * 1.3f + r * 0.9f));
            }
            for (int k = 12; k >= 0; k--)
            {
                float a = (200 + float(k) * 140 / 12) * 3.14159f / 180;
                outer.insertLast(Vec2(cos(a) * r * 0.62f, sin(a) * r * 0.62f + r * 0.9f));
            }
            trace(c, outer, r * 0.18f + 5, Art::Ink, true);
            c.polygon(outer, Art::Poo);
            for (int k = 0; k <= 12; k++)
            {
                float a = (210 + float(k) * 120 / 12) * 3.14159f / 180;
                inner.insertLast(Vec2(cos(a) * r * 1.12f, sin(a) * r * 1.12f + r * 0.9f));
            }
            trace(c, inner, r * 0.1f, Art::PooLight, false);
            // The bandana, knotted at the back.
            c.polygon(quad(Vec2(-r * 0.55f, -r * 0.45f), Vec2(r * 0.55f, -r * 0.45f), Vec2(r * 0.5f, -r * 0.22f), Vec2(-r * 0.5f, -r * 0.22f)), Art::Plunger);
            float flap = sin(time * 14) * r * 0.1f;
            c.polygon(Art::shape3(Vec2(-r * 0.5f, -r * 0.35f), Vec2(-r * 0.95f, -r * 0.6f + flap), Vec2(-r * 0.9f, -r * 0.2f + flap)), Art::Plunger);
            Art::face(c, Vec2(0, -r * 0.05f), r * 0.62f, mood, look, rotation, time);
            return true;
        }
        if (kind == Golden)
        {
            // Pure gold, sparkling, a choir somewhere.
            c.blend = BlendAdd;
            c.radial(0, 0, r * 2.2f, r * 2.2f, Color(1, 0.85f, 0.3f, 0.45f), Color(1, 0.7f, 0.1f, 0));
            c.blend = BlendAlpha;
            Art::gold(c, r);
            Art::face(c, Vec2(0, r * 0.05f), r * 0.85f, mood, look, rotation, time);
            for (int k = 0; k < 3; k++)
            {
                float a = time * 2 + float(k) * 2.1f;
                Art::sparkle(c, cos(a) * r * 1.3f, sin(a * 1.3f) * r * 1.1f, r * 0.25f * (0.6f + 0.4f * sin(time * 7 + float(k))), Art::GoldLight);
            }
            return true;
        }
        return false;
    }

    // ------------------------------------------------------------------ the Sanitation Squad

    // Eyes for any of the Squad: smug lids, or wide with fear. At a place on the face, of a size.
    void squadEyes(Canvas@ c, float x, float y, float s, float gap, float fear, const Vec2 &in look)
    {
        Vec2 eye = look.lengthSquared() > 1 ? look.normalized() * s * 0.25f : Vec2();
        for (int side = -1; side <= 1; side += 2)
        {
            float ex = x + float(side) * gap;
            c.circle(ex, y, s + 1.5f, Art::Ink);
            c.circle(ex, y, s, White);
            c.circle(ex + eye.x, y + eye.y, s * 0.5f, Black);
            if (fear <= 0.2f) c.rect(ex - s, y - s, s * 2, s * 0.9f, Color(0, 0, 0, 0.18f));
        }
    }

    void squadMouth(Canvas@ c, float x, float y, float s, float fear)
    {
        if (fear > 0.2f) c.ellipse(x, y, s * 0.4f, s * 0.55f, Art::Ink);
        else c.arc(x, y - s * 0.4f, s, max(2.0f, s * 0.2f), 25, 150, Art::Ink);
    }

    // A Bleach Boy: a bottle in sunglasses, a child-proof cap.
    void bleachBoy(Canvas@ c, float r, float fear, const Vec2 &in look, float time)
    {
        float w = r * 0.9f, h = r * 1.5f;
        c.roundRect(-w - 3, -h - 3, w * 2 + 6, h * 2 + 6, r * 0.45f, Art::Ink);
        c.roundRect(-w, -h, w * 2, h * 2, r * 0.4f, Color(0.92f, 0.95f, 1));
        c.rect(-w, -h * 0.15f, w * 2, h * 0.75f, Color(0.2f, 0.55f, 0.95f));
        c.rect(-w + 4, -h * 0.05f, w * 0.5f, h * 0.55f, Color(1, 1, 1, 0.3f));
        c.roundRect(-r * 0.4f - 3, -h - r * 0.55f - 3, r * 0.8f + 6, r * 0.6f + 6, 4, Art::Ink);
        c.roundRect(-r * 0.4f, -h - r * 0.55f, r * 0.8f, r * 0.6f, 3, Color(0.95f, 0.3f, 0.25f));
        c.rect(-w + 3, -h + 3, w * 0.25f, h * 1.6f, Color(1, 1, 1, 0.5f));
        // Sunglasses, pushed up when scared.
        if (fear > 0.2f)
        {
            squadEyes(c, 0, -h * 0.45f, r * 0.24f, r * 0.34f, fear, look);
            c.roundRect(-r * 0.72f, -h * 0.95f, r * 1.44f, r * 0.26f, 4, Art::Ink);
        }
        else
        {
            c.roundRect(-r * 0.75f, -h * 0.6f, r * 0.68f, r * 0.36f, 6, Art::Ink);
            c.roundRect(r * 0.07f, -h * 0.6f, r * 0.68f, r * 0.36f, 6, Art::Ink);
            c.line(-r * 0.6f, -h * 0.55f, -r * 0.3f, -h * 0.55f, 2, Color(1, 1, 1, 0.6f));
            c.line(r * 0.2f, -h * 0.55f, r * 0.5f, -h * 0.55f, 2, Color(1, 1, 1, 0.6f));
        }
        squadMouth(c, 0, h * 0.25f, r * 0.3f, fear);
    }

    // Soap-on-a-Rope: a pastel bar with a face, its rope through it.
    void soapRope(Canvas@ c, float r, float fear, const Vec2 &in look, float time)
    {
        float w = r * 1.2f, h = r * 0.8f;
        c.roundRect(-w - 3, -h - 3, w * 2 + 6, h * 2 + 6, r * 0.45f, Art::Ink);
        c.roundRect(-w, -h, w * 2, h * 2, r * 0.4f, Color(0.98f, 0.72f, 0.82f));
        c.roundRect(-w + 4, -h + 3, w * 2 - 8, h * 0.5f, r * 0.2f, Color(1, 0.88f, 0.93f));
        c.circle(0, -h * 0.65f, r * 0.16f + 2, Art::Ink);
        c.circle(0, -h * 0.65f, r * 0.16f, Color(0.55f, 0.3f, 0.35f));
        squadEyes(c, 0, -h * 0.05f, r * 0.22f, r * 0.38f, fear, look);
        squadMouth(c, 0, h * 0.55f, r * 0.25f, fear);
        // A bubble or two.
        float t = fraction(time * 0.6f);
        c.ring(w * 0.8f, -h - t * r, r * 0.12f + t * 3, 1.5f, Color(1, 1, 1, 1 - t));
    }

    // An Air Freshener: a pine tree card on a string.
    void freshener(Canvas@ c, float r, float fear, const Vec2 &in look, float time)
    {
        array<Vec2> tree = { Vec2(0, -r * 1.5f), Vec2(r * 0.55f, -r * 0.6f), Vec2(r * 0.3f, -r * 0.6f), Vec2(r * 0.85f, r * 0.3f),
                             Vec2(r * 0.45f, r * 0.3f), Vec2(r * 1.05f, r * 1.2f), Vec2(r * 0.18f, r * 1.2f), Vec2(r * 0.18f, r * 1.55f),
                             Vec2(-r * 0.18f, r * 1.55f), Vec2(-r * 0.18f, r * 1.2f), Vec2(-r * 1.05f, r * 1.2f), Vec2(-r * 0.45f, r * 0.3f),
                             Vec2(-r * 0.85f, r * 0.3f), Vec2(-r * 0.3f, -r * 0.6f), Vec2(-r * 0.55f, -r * 0.6f) };
        trace(c, tree, 6, Art::Ink, true);
        c.polygon(tree, Color(0.2f, 0.72f, 0.35f));
        c.line(-r * 0.2f, -r * 1.1f, -r * 0.45f, -r * 0.7f, 3, Color(0.6f, 0.95f, 0.6f));
        squadEyes(c, 0, r * 0.1f, r * 0.2f, r * 0.3f, fear, look);
        squadMouth(c, 0, r * 0.75f, r * 0.22f, fear);
    }

    // Sergeant Plunger: a red rubber cup on a handle, in a tin helmet, with a moustache.
    void plunger(Canvas@ c, float r, float fear, const Vec2 &in look, float time)
    {
        c.line(0, 0, 0, -r * 2.1f, r * 0.34f + 5, Art::Ink);
        c.line(0, 0, 0, -r * 2.1f, r * 0.34f, Color(0.78f, 0.55f, 0.3f));
        // The helmet on top of the handle.
        c.arc(0, -r * 2.05f, r * 0.55f, r * 0.55f, 180, 360, Art::Ink);
        c.arc(0, -r * 2.05f, r * 0.5f, r * 0.5f, 180, 360, Color(0.42f, 0.5f, 0.32f));
        c.rect(-r * 0.75f, -r * 2.1f, r * 1.5f, r * 0.14f, Art::Ink);
        // The cup.
        c.arc(0, r * 0.75f, r * 1.05f, r * 1.05f, 180, 360, Art::Ink);
        c.arc(0, r * 0.75f, r * 0.98f, r * 0.98f, 180, 360, Art::Plunger);
        c.rect(-r * 1.1f, r * 0.62f, r * 2.2f, r * 0.24f, Art::Ink);
        c.rect(-r * 1.05f, r * 0.65f, r * 2.1f, r * 0.17f, Color(0.7f, 0.1f, 0.1f));
        c.arc(0, r * 0.75f, r * 0.8f, r * 0.12f, 200, 250, Art::PlungerLight);
        squadEyes(c, 0, r * 0.1f, r * 0.2f, r * 0.32f, fear, look);
        // A grand moustache.
        c.ellipse(-r * 0.25f, r * 0.42f, r * 0.28f, r * 0.1f, Art::Ink);
        c.ellipse(r * 0.25f, r * 0.42f, r * 0.28f, r * 0.1f, Art::Ink);
    }

    // A Rubber Glove Grabber: a pink washing-up glove, fingers up, a rolled cuff, a face on its palm. open is how far
    // its fingers spread.
    void glove(Canvas@ c, float r, float fear, const Vec2 &in look, float time, float open)
    {
        Color pink(1, 0.52f, 0.7f), light(1, 0.78f, 0.87f), crease(0.85f, 0.35f, 0.5f);
        float spread = 0.4f + 0.8f * open;
        array<float> tall = { 0.7f, 0.85f, 0.82f, 0.62f };
        // Ink first, then the pink over it, so the fingers and the palm make one outline.
        for (int pass = 0; pass < 2; pass++)
        {
            float e = pass == 0 ? 3.0f : 0.0f;
            Color fill = pass == 0 ? Art::Ink : pink;
            for (int k = 0; k < 4; k++)
            {
                c.push();
                c.translate(-r * 0.42f + float(k) * r * 0.28f, -r * 0.35f);
                c.rotate((-24 + float(k) * 16) * spread);
                float fw = r * 0.27f, fh = r * tall[uint(k)];
                c.roundRect(-fw * 0.5f - e, -fh - e, fw + e * 2, fh + e * 2, fw * 0.5f + e, fill);
                if (pass == 1) c.line(-fw * 0.3f, -fh * 0.45f, fw * 0.3f, -fh * 0.45f, 1.5f, crease);
                if (pass == 1) c.roundRect(-fw * 0.25f, -fh + 2, fw * 0.25f, fh * 0.45f, fw * 0.12f, light);
                c.pop();
            }
            c.push();
            c.translate(r * 0.5f, r * 0.15f);
            c.rotate(55 + 15 * open);
            c.roundRect(-r * 0.15f - e, -r * 0.6f - e, r * 0.3f + e * 2, r * 0.6f + e * 2, r * 0.15f + e, fill);
            c.pop();
            c.roundRect(-r * 0.62f - e, -r * 0.5f - e, r * 1.24f + e * 2, r * 1.05f + e * 2, r * 0.3f + e, fill);
            // The cuff, rolled over, a little wider.
            c.roundRect(-r * 0.7f - e, r * 0.45f - e, r * 1.4f + e * 2, r * 0.42f + e * 2, r * 0.12f + e, pass == 0 ? Art::Ink : light);
        }
        for (int k = 0; k < 5; k++) c.line(-r * 0.55f + float(k) * r * 0.27f, r * 0.5f, -r * 0.55f + float(k) * r * 0.27f, r * 0.82f, 1.5f, crease);
        c.roundRect(-r * 0.5f, -r * 0.42f, r * 0.22f, r * 0.6f, r * 0.1f, Color(1, 1, 1, 0.3f));
        squadEyes(c, 0, -r * 0.1f, r * 0.18f, r * 0.26f, fear, look);
        squadMouth(c, 0, r * 0.27f, r * 0.2f, fear);
    }

    // Sir Wipes-a-Lot: a knight in toilet-roll armour: a roll for a body, a roll for a great helm with its cardboard
    // tube showing on top and a plume in it, a roll-end shield and a toilet brush for a sword. Once the armour has
    // unrolled, a little brush.
    void knight(Canvas@ c, float r, float fear, const Vec2 &in look, float time, bool armoured)
    {
        if (!armoured)
        {
            Art::scrubbie(c, Vec2(), r * 0.8f, 0, fear, look, time);
            return;
        }
        Color paper(0.98f, 0.96f, 0.9f), shade(0.84f, 0.81f, 0.74f), tube(0.72f, 0.52f, 0.3f), tubeDark(0.42f, 0.28f, 0.14f);
        // The sword: a toilet brush, held up behind.
        c.line(r * 0.85f, r * 0.3f, r * 1.05f, -r * 1.2f, 7, Art::Ink);
        c.line(r * 0.85f, r * 0.3f, r * 1.05f, -r * 1.2f, 4, Color(0.3f, 0.5f, 0.9f));
        for (int k = 0; k < 10; k++)
        {
            float a = float(k) * 36 * 3.14159f / 180;
            c.line(r * 1.08f, -r * 1.42f, r * 1.08f + cos(a) * r * 0.24f, -r * 1.42f + sin(a) * r * 0.3f, 3, Color(0.75f, 0.88f, 0.95f));
        }
        c.ellipse(r * 1.08f, -r * 1.42f, r * 0.12f, r * 0.17f, Color(0.6f, 0.75f, 0.85f));
        // The body: a roll, wrapped round.
        c.roundRect(-r * 0.8f - 3, -r * 0.95f - 3, r * 1.6f + 6, r * 2.05f + 6, r * 0.25f, Art::Ink);
        c.roundRect(-r * 0.8f, -r * 0.95f, r * 1.6f, r * 2.05f, r * 0.22f, paper);
        c.rect(r * 0.45f, -r * 0.9f, r * 0.3f, r * 1.95f, shade);
        for (int k = 0; k < 3; k++)
            for (float x = -r * 0.7f; x < r * 0.7f; x += 5)
                c.rect(x, -r * 0.4f + float(k) * r * 0.5f, 2.5f, 1.5f, shade);
        // The helm: a roll on its end, the tube's hollow on top, a slit to see out of.
        float top = -r * 2.0f;
        c.roundRect(-r * 0.68f - 3, top - 3, r * 1.36f + 6, r * 1.1f + 6, r * 0.2f, Art::Ink);
        c.roundRect(-r * 0.68f, top, r * 1.36f, r * 1.1f, r * 0.18f, paper);
        c.rect(r * 0.38f, top + 3, r * 0.26f, r * 1.04f, shade);
        c.ellipse(0, top + 1, r * 0.68f, r * 0.2f, Art::Ink);
        c.ellipse(0, top + 1, r * 0.64f, r * 0.16f, paper);
        c.ellipse(0, top + 1, r * 0.3f, r * 0.1f, tube);
        c.ellipse(0, top + 2, r * 0.22f, r * 0.06f, tubeDark);
        // The plume, out of the tube: a red feather curling back, waving.
        float wave = sin(time * 4) * 6;
        for (int pass = 0; pass < 2; pass++)
            for (int k = 0; k < 4; k++)
            {
                Vec2 p = Vec2(-float(k) * r * 0.16f, top - r * 0.15f - float(k) * r * 0.2f + float(k * k) * r * 0.04f).rotated(wave * float(k) * 0.3f);
                float big = r * (0.2f - 0.025f * float(k));
                if (pass == 0) c.ellipse(p.x, p.y, big + 3, big * 0.75f + 3, Art::Ink);
                else c.ellipse(p.x, p.y, big, big * 0.75f, k % 2 == 0 ? Art::Plunger : Art::PlungerLight);
            }
        c.ellipse(0, top + 1, r * 0.3f, r * 0.1f, tube);
        // The visor slit, eyes glinting inside.
        float slit = top + r * 0.42f;
        c.roundRect(-r * 0.52f, slit, r * 1.04f, r * (fear > 0.2f ? 0.3f : 0.22f), 3, Art::Ink);
        Vec2 eye = look.lengthSquared() > 1 ? look.normalized() * r * 0.06f : Vec2();
        float s = fear > 0.2f ? r * 0.1f : r * 0.07f;
        c.circle(-r * 0.2f + eye.x, slit + r * 0.11f, s, White);
        c.circle(r * 0.2f + eye.x, slit + r * 0.11f, s, White);
        // Rivets down the helm's front.
        c.line(0, slit + r * 0.35f, 0, top + r * 1.05f, 2, shade);
        // The shield: a roll's end, with its tube in the middle.
        c.circle(-r * 0.55f, r * 0.25f, r * 0.55f + 3, Art::Ink);
        c.circle(-r * 0.55f, r * 0.25f, r * 0.55f, paper);
        c.ring(-r * 0.55f, r * 0.25f, r * 0.38f, 1.5f, shade);
        c.circle(-r * 0.55f, r * 0.25f, r * 0.2f + 2, Art::Ink);
        c.circle(-r * 0.55f, r * 0.25f, r * 0.2f, tube);
        c.circle(-r * 0.55f, r * 0.25f, r * 0.1f, tubeDark);
    }

    // The Hand Dryer: chrome, a nozzle, a light; it can't be hurt. on: whether it is blowing.
    void dryer(Canvas@ c, float w, float h, bool on, float time)
    {
        c.roundRect(-w * 0.5f - 3, -h * 0.5f - 3, w + 6, h + 6, 10, Art::Ink);
        c.gradient(-w * 0.5f, -h * 0.5f, w, h, Color(0.92f, 0.94f, 0.97f), Color(0.6f, 0.64f, 0.7f));
        c.rect(-w * 0.5f + 6, -h * 0.5f + 4, w * 0.15f, h - 8, Color(1, 1, 1, 0.5f));
        c.roundRect(-w * 0.25f, h * 0.5f - 2, w * 0.5f, h * 0.22f, 6, Art::Ink);
        c.roundRect(-w * 0.22f, h * 0.5f, w * 0.44f, h * 0.17f, 5, Color(0.4f, 0.42f, 0.46f));
        c.circle(w * 0.3f, -h * 0.25f, 5, Art::Ink);
        c.circle(w * 0.3f, -h * 0.25f, 3.5f, on ? Color(0.2f, 1, 0.3f) : Color(0.5f, 0.15f, 0.1f));
        // A grumpy face.
        Vec2 none;
        squadEyes(c, -w * 0.1f, -h * 0.05f, 6, 12, 0, none);
        c.line(-w * 0.2f, h * 0.22f, w * 0.0f, h * 0.2f, 3, Art::Ink);
    }

    // ------------------------------------------------------------------ bosses

    // Captain Cistern: a cistern on stilts in a captain's hat. hurt 0 to 1 as he fills and overflows.
    void cistern(Canvas@ c, float r, float fear, const Vec2 &in look, float time, float hurt)
    {
        float w = r * 1.5f, h = r;
        // Stilts.
        for (int side = -1; side <= 1; side += 2)
        {
            c.line(float(side) * w * 0.6f, h, float(side) * w * 0.75f, h + r * 1.4f, 9, Art::Ink);
            c.line(float(side) * w * 0.6f, h, float(side) * w * 0.75f, h + r * 1.4f, 5, Color(0.75f, 0.78f, 0.82f));
            c.ellipse(float(side) * w * 0.75f, h + r * 1.4f, r * 0.25f + 3, r * 0.1f + 3, Art::Ink);
            c.ellipse(float(side) * w * 0.75f, h + r * 1.4f, r * 0.25f, r * 0.1f, Color(0.75f, 0.78f, 0.82f));
        }
        c.roundRect(-w - 4, -h - 4, w * 2 + 8, h * 2 + 8, 10, Art::Ink);
        c.roundRect(-w, -h, w * 2, h * 2, 8, Color(0.96f, 0.97f, 0.99f));
        c.rect(-w + 6, -h + 6, w * 0.25f, h * 2 - 12, Color(1, 1, 1, 0.7f));
        // Water showing, rising as he is hurt, spilling over at the end.
        float level = h * (0.7f - 1.3f * hurt);
        c.rect(-w + 4, level, w * 2 - 8, h - level - 4, Color(0.4f, 0.7f, 0.95f, 0.55f));
        if (hurt > 0.6f)
            for (int k = 0; k < 5; k++)
            {
                float x = -w + float(k) * w * 0.5f;
                float t = fraction(time * 2 + float(k) * 0.3f);
                c.line(x, -h, x + 4, -h + t * h * 2.5f, 4, Color(0.45f, 0.75f, 1, 0.7f));
            }
        // The lid and the flush handle.
        c.roundRect(-w - 8, -h - 18, w * 2 + 16, 18, 6, Art::Ink);
        c.roundRect(-w - 5, -h - 15, w * 2 + 10, 12, 5, Color(0.9f, 0.92f, 0.95f));
        c.line(w - 6, -h + 14, w + 20, -h + 6, 9, Art::Ink);
        c.line(w - 6, -h + 14, w + 20, -h + 6, 5, Color(0.75f, 0.78f, 0.82f));
        c.circle(w - 6, -h + 14, 6, Art::Ink);
        c.circle(w - 6, -h + 14, 4, Color(0.85f, 0.88f, 0.92f));
        // A captain's hat.
        float hat = -h - 17;
        c.roundRect(-r * 0.7f - 3, hat - r * 0.6f - 3, r * 1.4f + 6, r * 0.6f + 6, 8, Art::Ink);
        c.roundRect(-r * 0.7f, hat - r * 0.6f, r * 1.4f, r * 0.6f, 7, White);
        c.rect(-r * 0.7f, hat - r * 0.3f, r * 1.4f, r * 0.16f, Color(0.15f, 0.2f, 0.45f));
        c.roundRect(-r * 0.95f - 3, hat - r * 0.14f - 3, r * 1.9f + 6, r * 0.14f + 6, 4, Art::Ink);
        c.roundRect(-r * 0.95f, hat - r * 0.14f, r * 1.9f, r * 0.14f, 3, Color(0.1f, 0.12f, 0.25f));
        c.circle(0, hat - r * 0.38f, r * 0.13f + 2, Art::Ink);
        c.circle(0, hat - r * 0.38f, r * 0.13f, Art::Gold);
        squadEyes(c, 0, -h * 0.2f, r * 0.22f, r * 0.45f, fear, look);
        // A captain's beard.
        c.arc(0, h * 0.05f, r * 0.6f, r * 0.25f, 20, 160, Color(0.95f, 0.95f, 0.95f));
        c.arc(0, h * 0.05f, r * 0.6f, 3, 20, 160, Art::Ink);
        squadMouth(c, 0, h * 0.35f, r * 0.25f, fear);
    }

    // Madame Potpourri: a fancy bowl of dried petals with a face, pearls, and a scented cloud about her.
    void potpourri(Canvas@ c, float r, float fear, const Vec2 &in look, float time, float cloud)
    {
        if (cloud > 0)
        {
            for (int k = 0; k < 8; k++)
            {
                float a = time * 0.8f + float(k) * 0.785f;
                float d = r * (1.7f + 0.2f * sin(time * 2 + float(k)));
                c.circle(cos(a) * d, sin(a) * d * 0.7f - r * 0.2f, r * 0.55f, Color(0.95f, 0.7f, 0.9f, 0.22f * cloud));
            }
        }
        // Petals heaped up for hair: a mound, petals all over it.
        c.ellipse(0, -r * 0.3f, r * 0.95f + 3, r * 0.5f + 3, Art::Ink);
        c.ellipse(0, -r * 0.3f, r * 0.95f, r * 0.5f, Color(0.5f, 0.25f, 0.35f));
        for (int k = 0; k < 7; k++)
        {
            array<Color> inner = { Color(0.95f, 0.65f, 0.3f), Color(0.85f, 0.3f, 0.45f), Color(0.6f, 0.35f, 0.7f) };
            Vec2 p = Vec2(-r * 0.5f + float(k) * r * 0.17f, -r * 0.45f - sin(float(k) * 0.45f) * r * 0.18f);
            c.ellipse(p.x, p.y, r * 0.22f + 2, r * 0.13f + 2, Art::Ink);
            c.ellipse(p.x, p.y, r * 0.22f, r * 0.13f, inner[uint(k % 3)]);
        }
        for (int k = 0; k < 14; k++)
        {
            float a = float(k) * 0.45f + 3.4f;
            Vec2 p = Vec2(cos(a) * r * 0.75f, -r * 0.45f + sin(a) * r * 0.45f);
            array<Color> petal = { Color(0.85f, 0.3f, 0.45f), Color(0.6f, 0.35f, 0.7f), Color(0.95f, 0.65f, 0.3f) };
            c.ellipse(p.x, p.y, r * 0.25f + 2, r * 0.15f + 2, Art::Ink);
            c.ellipse(p.x, p.y, r * 0.25f, r * 0.15f, petal[uint(k % 3)]);
        }
        c.arc(0, -r * 0.2f, r * 1.1f, r * 1.0f, 0, 180, Art::Ink);
        c.arc(0, -r * 0.2f, r * 1.04f, r * 0.94f, 0, 180, Color(0.95f, 0.95f, 1));
        c.arc(0, -r * 0.2f, r * 0.85f, r * 0.12f, 20, 160, Color(0.55f, 0.65f, 0.95f));
        c.rect(-r * 1.12f, -r * 0.26f, r * 2.24f, r * 0.14f, Art::Ink);
        for (int k = 0; k < 9; k++) c.circle(-r * 0.8f + float(k) * r * 0.2f, r * 0.15f + sin(float(k) * 0.4f) * 4, r * 0.08f, Color(1, 0.98f, 0.92f));
        squadEyes(c, 0, r * 0.38f, r * 0.17f, r * 0.33f, fear, look);
        // Long lashes.
        for (int side = -1; side <= 1; side += 2)
            for (int k = 0; k < 3; k++)
                c.line(float(side) * r * 0.33f + float(k - 1) * 4, r * 0.38f - r * 0.18f, float(side) * r * 0.33f + float(k - 1) * 6, r * 0.38f - r * 0.3f, 2, Art::Ink);
        c.ellipse(0, r * 0.65f, r * 0.12f, r * 0.08f, Color(0.85f, 0.15f, 0.3f));
    }

    // The Grizzly Plumber: a brown bear in blue dungarees, a big wrench.
    void grizzly(Canvas@ c, float r, float fear, const Vec2 &in look, float time)
    {
        Color fur(0.5f, 0.3f, 0.15f), furLight(0.66f, 0.45f, 0.26f), denim(0.2f, 0.35f, 0.7f);
        // Body.
        c.ellipse(0, r * 0.45f, r * 1.0f + 3, r * 1.0f + 3, Art::Ink);
        c.ellipse(0, r * 0.45f, r * 1.0f, r * 1.0f, fur);
        c.roundRect(-r * 0.75f, r * 0.05f, r * 1.5f, r * 1.3f, r * 0.3f, denim);
        c.rect(-r * 0.6f, -r * 0.25f, r * 0.15f, r * 0.4f, denim);
        c.rect(r * 0.45f, -r * 0.25f, r * 0.15f, r * 0.4f, denim);
        c.circle(-r * 0.52f, r * 0.12f, 4, Art::Gold);
        c.circle(r * 0.52f, r * 0.12f, 4, Art::Gold);
        // Head, ears, snout.
        for (int side = -1; side <= 1; side += 2)
        {
            c.circle(float(side) * r * 0.55f, -r * 0.95f, r * 0.26f + 3, Art::Ink);
            c.circle(float(side) * r * 0.55f, -r * 0.95f, r * 0.26f, fur);
            c.circle(float(side) * r * 0.55f, -r * 0.95f, r * 0.13f, furLight);
        }
        c.circle(0, -r * 0.55f, r * 0.72f + 3, Art::Ink);
        c.circle(0, -r * 0.55f, r * 0.72f, fur);
        c.ellipse(0, -r * 0.3f, r * 0.36f, r * 0.26f, furLight);
        c.ellipse(0, -r * 0.42f, r * 0.13f, r * 0.09f, Art::Ink);
        squadEyes(c, 0, -r * 0.72f, r * 0.15f, r * 0.28f, fear, look);
        // Angry brows.
        c.line(-r * 0.45f, -r * 0.98f, -r * 0.12f, -r * 0.88f, 4, Art::Ink);
        c.line(r * 0.45f, -r * 0.98f, r * 0.12f, -r * 0.88f, 4, Art::Ink);
        squadMouth(c, 0, -r * 0.18f, r * 0.18f, fear);
        // A big pipe wrench, raised in his paw.
        float swing = sin(time * 2) * 8;
        c.push();
        c.translate(r * 0.9f, -r * 0.05f);
        c.rotate(25 + swing);
        Color steel(0.72f, 0.75f, 0.8f), steelDark(0.45f, 0.48f, 0.53f);
        c.roundRect(-r * 0.1f - 3, -r * 1.45f - 3, r * 0.2f + 6, r * 1.5f + 6, 4, Art::Ink);
        c.roundRect(-r * 0.1f, -r * 1.45f, r * 0.2f, r * 1.5f, 3, Art::Plunger);
        c.rect(-r * 0.04f, -r * 1.4f, r * 0.05f, r * 1.4f, Color(1, 1, 1, 0.35f));
        // The head: a fixed jaw and a hook, with the knurled nut between.
        c.roundRect(-r * 0.2f - 3, -r * 1.8f - 3, r * 0.4f + 6, r * 0.42f + 6, 4, Art::Ink);
        c.roundRect(-r * 0.2f, -r * 1.8f, r * 0.4f, r * 0.42f, 3, steel);
        c.roundRect(-r * 0.2f - 3, -r * 2.05f - 3, r * 0.62f + 6, r * 0.2f + 6, 4, Art::Ink);
        c.roundRect(-r * 0.2f, -r * 2.05f, r * 0.62f, r * 0.2f, 3, steel);
        c.rect(r * 0.2f, -r * 1.85f, r * 0.22f, r * 0.07f, Art::Ink);
        for (int k = 0; k < 4; k++) c.line(-r * 0.16f, -r * 1.72f + float(k) * r * 0.08f, r * 0.16f, -r * 1.72f + float(k) * r * 0.08f, 1.5f, steelDark);
        c.pop();
        // His paw round the handle.
        c.circle(r * 0.9f, -r * 0.05f, r * 0.24f + 3, Art::Ink);
        c.circle(r * 0.9f, -r * 0.05f, r * 0.24f, fur);
        c.circle(r * 0.86f, -r * 0.1f, r * 0.1f, furLight);
    }

    // The Sewer Croc-o-Clean: a fat green crocodile facing right, a scrubbing brush on his back, a long snout full of
    // teeth that interlock when shut. open 0 to 1 is how far his jaws gape; full 0 to 1 how much Ronnie is in there.
    void croc(Canvas@ c, float r, float fear, const Vec2 &in look, float time, float open, float full)
    {
        Color green(0.32f, 0.64f, 0.3f), dark(0.2f, 0.45f, 0.2f), light(0.5f, 0.8f, 0.42f), belly(0.88f, 0.9f, 0.62f);
        Color wood(0.68f, 0.45f, 0.22f), bristle(0.95f, 0.85f, 0.4f);
        Vec2 hinge(r * 0.45f, -r * 0.02f);
        float up = open * 34, down = open * 12;
        // The jaws' shapes about the hinge: the top one with a bump for the eye and one for the nostrils.
        array<Vec2> top = { Vec2(-r * 0.2f, r * 0.02f), Vec2(-r * 0.15f, -r * 0.38f), Vec2(r * 0.12f, -r * 0.5f), Vec2(r * 0.38f, -r * 0.42f),
                            Vec2(r * 0.55f, -r * 0.26f), Vec2(r * 1.12f, -r * 0.2f), Vec2(r * 1.28f, -r * 0.3f), Vec2(r * 1.42f, -r * 0.24f),
                            Vec2(r * 1.48f, -r * 0.08f), Vec2(r * 1.42f, 0) };
        array<Vec2> bottom = { Vec2(-r * 0.15f, 0), Vec2(r * 1.36f, 0), Vec2(r * 1.4f, r * 0.1f), Vec2(r * 1.28f, r * 0.2f),
                               Vec2(r * 0.3f, r * 0.24f), Vec2(-r * 0.1f, r * 0.2f) };
        array<Vec2> topNow, bottomNow;
        for (uint i = 0; i < top.length(); i++) topNow.insertLast(hinge + top[i].rotated(-up));
        for (uint i = 0; i < bottom.length(); i++) bottomNow.insertLast(hinge + bottom[i].rotated(down));
        // Legs, behind: stubby, with toes.
        for (int k = 0; k < 2; k++)
        {
            float x = -r * 0.95f + float(k) * r * 1.0f;
            c.roundRect(x - 3, r * 0.15f - 3, r * 0.34f + 6, r * 0.5f + 6, r * 0.14f, Art::Ink);
            c.roundRect(x, r * 0.15f, r * 0.34f, r * 0.5f, r * 0.12f, dark);
            for (int t = 0; t < 3; t++) c.circle(x + r * 0.07f + float(t) * r * 0.11f, r * 0.64f, r * 0.07f, dark);
        }
        // The tail, a tapering curl to the left.
        array<Vec2> tail = { Vec2(-r * 0.8f, -r * 0.3f), Vec2(-r * 1.45f, -r * 0.2f), Vec2(-r * 1.85f, -r * 0.35f + sin(time * 2) * r * 0.08f),
                             Vec2(-r * 1.55f, -r * 0.02f), Vec2(-r * 0.8f, r * 0.3f) };
        trace(c, tail, 6, Art::Ink, true);
        c.polygon(tail, green);
        // The inside of the mouth, behind the jaws: a throat back by the hinge, open at the front between the teeth.
        if (open > 0.05f)
        {
            float mid = (down - up) * 0.5f;
            array<Vec2> mouth = { hinge + Vec2(-r * 0.05f, r * 0.04f), hinge + Vec2(r * 1.25f, r * 0.08f).rotated(-up),
                                  hinge + Vec2(r * 0.85f, 0).rotated(mid), hinge + Vec2(r * 1.2f, -r * 0.08f).rotated(down) };
            c.polygon(mouth, Color(0.5f, 0.07f, 0.12f));
            Vec2 tongue = hinge + Vec2(r * 0.55f, -r * 0.02f).rotated(down * 0.5f + mid * 0.5f);
            c.ellipse(tongue.x, tongue.y, r * 0.3f, r * 0.05f + r * 0.04f * open, Color(0.92f, 0.42f, 0.48f));
            if (full > 0)
            {
                Vec2 inside = hinge + Vec2(r * 0.35f, 0).rotated(mid);
                c.ellipse(inside.x, inside.y, r * 0.3f * full + 2, r * 0.1f * full + 2, Art::Ink);
                c.ellipse(inside.x, inside.y, r * 0.3f * full, r * 0.1f * full, Art::Poo);
            }
        }
        // The body, its belly, and the scrubbing brush strapped on his back.
        c.ellipse(-r * 0.25f, 0, r * 1.0f + 3, r * 0.55f + 3, Art::Ink);
        c.ellipse(-r * 0.25f, 0, r * 1.0f, r * 0.55f, green);
        c.ellipse(-r * 0.25f, r * 0.24f, r * 0.85f, r * 0.24f, belly);
        for (int k = 0; k < 4; k++) c.line(-r * 0.9f + float(k) * r * 0.4f, r * 0.12f, -r * 0.85f + float(k) * r * 0.4f, r * 0.42f, 1.5f, Color(0.7f, 0.74f, 0.45f));
        for (int k = 0; k < 9; k++)
        {
            float x = -r * 0.95f + float(k) * r * 0.2f;
            c.line(x, -r * 0.66f, x - r * 0.04f, -r * 0.98f, 3.5f, Art::Ink);
            c.line(x, -r * 0.66f, x - r * 0.04f, -r * 0.96f, 2, bristle);
        }
        c.roundRect(-r * 1.05f - 2.5f, -r * 0.72f - 2.5f, r * 1.75f + 5, r * 0.2f + 5, r * 0.08f, Art::Ink);
        c.roundRect(-r * 1.05f, -r * 0.72f, r * 1.75f, r * 0.2f, r * 0.07f, wood);
        c.rect(-r * 1.0f, -r * 0.7f, r * 1.65f, r * 0.05f, Color(1, 1, 1, 0.25f));
        // Spots on his hide.
        c.circle(-r * 0.6f, -r * 0.15f, r * 0.09f, dark);
        c.circle(-r * 0.3f, -r * 0.3f, r * 0.07f, dark);
        c.circle(r * 0.05f, -r * 0.1f, r * 0.08f, dark);
        // The bottom jaw, then its teeth, pointing up.
        trace(c, bottomNow, 5, Art::Ink, true);
        c.polygon(bottomNow, light);
        for (int k = 0; k < 6; k++)
        {
            float x = r * (0.32f + 0.18f * float(k));
            c.polygon(Art::shape3(hinge + Vec2(x + r * 0.06f, 0).rotated(down), hinge + Vec2(x + r * 0.16f, 0).rotated(down), hinge + Vec2(x + r * 0.11f, -r * 0.11f).rotated(down)), White);
        }
        // The top jaw, its teeth pointing down, the nostrils, and the eye on its bump.
        for (int k = 0; k < 6; k++)
        {
            float x = r * (0.28f + 0.18f * float(k));
            Vec2 a = hinge + Vec2(x, 0).rotated(-up), b = hinge + Vec2(x + r * 0.1f, 0).rotated(-up), t = hinge + Vec2(x + r * 0.05f, r * 0.13f).rotated(-up);
            c.polygon(Art::shape3(a + Vec2(-1.5f, 0), b + Vec2(1.5f, 0), t + Vec2(0, 2)), Art::Ink);
            c.polygon(Art::shape3(a, b, t), White);
        }
        trace(c, topNow, 5, Art::Ink, true);
        c.polygon(topNow, green);
        Vec2 shine = hinge + Vec2(r * 0.8f, -r * 0.14f).rotated(-up);
        c.ellipse(shine.x, shine.y, r * 0.3f, r * 0.04f, light);
        Vec2 nose = hinge + Vec2(r * 1.3f, -r * 0.25f).rotated(-up);
        c.circle(nose.x, nose.y, r * 0.05f, Art::Ink);
        Vec2 eye = hinge + Vec2(r * 0.14f, -r * 0.44f).rotated(-up);
        c.circle(eye.x, eye.y, r * 0.2f + 3, Art::Ink);
        c.circle(eye.x, eye.y, r * 0.2f, Color(1, 0.95f, 0.5f));
        Vec2 pupil = look.lengthSquared() > 1 ? look.normalized() * r * 0.05f : Vec2();
        float slit = fear > 0.2f ? r * 0.1f : r * 0.05f;
        c.ellipse(eye.x + pupil.x, eye.y + pupil.y, slit, r * 0.14f, Art::Ink);
        // A heavy lid, lazy, or lifted when scared.
        if (fear <= 0.2f) c.arc(eye.x, eye.y, r * 0.22f, r * 0.11f, 190, 350, dark);
        c.line(eye.x - r * 0.24f, eye.y - r * 0.22f + (fear > 0.2f ? -r * 0.06f : r * 0.02f), eye.x + r * 0.22f, eye.y - r * 0.14f, 4, Art::Ink);
    }

    // Captain Zero-G: a space toilet in a bubble helmet, a suction hose waving.
    void zeroG(Canvas@ c, float r, float fear, const Vec2 &in look, float time)
    {
        // The hose, waving.
        array<Vec2> hose;
        for (int k = 0; k <= 10; k++)
        {
            float t = float(k) / 10;
            hose.insertLast(Vec2(-r * 0.8f - t * r * 1.6f, sin(time * 3 + t * 5) * r * 0.35f * t));
        }
        trace(c, hose, r * 0.3f + 5, Art::Ink, false);
        trace(c, hose, r * 0.3f, Color(0.55f, 0.58f, 0.62f), false);
        c.circle(hose[10].x, hose[10].y, r * 0.28f, Art::Ink);
        c.circle(hose[10].x, hose[10].y, r * 0.2f, Color(0.15f, 0.15f, 0.2f));
        // The toilet body.
        c.roundRect(-r * 0.9f - 3, -r * 0.2f - 3, r * 1.8f + 6, r * 1.2f + 6, r * 0.35f, Art::Ink);
        c.roundRect(-r * 0.9f, -r * 0.2f, r * 1.8f, r * 1.2f, r * 0.33f, Color(0.95f, 0.96f, 1));
        c.rect(-r * 0.6f, r * 0.2f, r * 1.2f, r * 0.1f, Color(0.95f, 0.55f, 0.1f));
        c.rect(-r * 0.6f, r * 0.42f, r * 1.2f, r * 0.1f, Color(0.95f, 0.55f, 0.1f));
        // The bubble helmet with a face inside.
        c.circle(0, -r * 0.65f, r * 0.75f + 3, Art::Ink);
        c.circle(0, -r * 0.65f, r * 0.75f, Color(0.75f, 0.9f, 1, 0.5f));
        c.circle(0, -r * 0.62f, r * 0.5f, Color(0.97f, 0.97f, 1));
        squadEyes(c, 0, -r * 0.7f, r * 0.13f, r * 0.2f, fear, look);
        squadMouth(c, 0, -r * 0.42f, r * 0.15f, fear);
        c.arc(-r * 0.25f, -r * 0.95f, r * 0.35f, 4, 200, 260, Color(1, 1, 1, 0.8f));
        // An antenna blinking.
        c.line(0, -r * 1.4f, 0, -r * 1.75f, 3, Art::Ink);
        c.circle(0, -r * 1.78f, 5, fraction(time) < 0.5f ? Color(1, 0.2f, 0.2f) : Color(0.4f, 0.1f, 0.1f));
    }

    // Lord Flushington: a gold-plated toilet, seen from the front: a crown for a lid on his tank, a monocle and
    // twirled moustache on its face, a seat of red velvet on the bowl, and the bowl narrowing to a flared foot.
    void flushington(Canvas@ c, float r, float fear, const Vec2 &in look, float time)
    {
        Color gold = Art::Gold, dark = Art::GoldDark, light = Art::GoldLight;
        Color velvet(0.75f, 0.1f, 0.2f), velvetLight(0.95f, 0.35f, 0.45f);
        // The bowl and its foot, one outline: wide at the rim, in at the waist, out again at the floor.
        array<Vec2> bowl = { Vec2(-r * 1.0f, r * 0.15f), Vec2(r * 1.0f, r * 0.15f), Vec2(r * 0.9f, r * 0.5f), Vec2(r * 0.55f, r * 0.78f),
                             Vec2(r * 0.38f, r * 0.95f), Vec2(r * 0.45f, r * 1.15f), Vec2(r * 0.6f, r * 1.22f), Vec2(-r * 0.6f, r * 1.22f),
                             Vec2(-r * 0.45f, r * 1.15f), Vec2(-r * 0.38f, r * 0.95f), Vec2(-r * 0.55f, r * 0.78f), Vec2(-r * 0.9f, r * 0.5f) };
        trace(c, bowl, 6, Art::Ink, true);
        c.polygon(bowl, gold);
        array<Vec2> under = { Vec2(r * 0.4f, r * 0.2f), Vec2(r * 0.98f, r * 0.2f), Vec2(r * 0.88f, r * 0.5f), Vec2(r * 0.53f, r * 0.77f),
                              Vec2(r * 0.36f, r * 0.95f), Vec2(r * 0.43f, r * 1.15f), Vec2(r * 0.58f, r * 1.2f), Vec2(r * 0.2f, r * 1.2f),
                              Vec2(r * 0.15f, r * 0.9f), Vec2(r * 0.35f, r * 0.6f) };
        c.polygon(under, dark);
        c.ellipse(-r * 0.55f, r * 0.38f, r * 0.12f, r * 0.2f, light);
        c.line(-r * 0.62f, r * 1.18f, r * 0.62f, r * 1.18f, 3, dark);
        // The seat: red velvet, a gold rim, the dark of the bowl inside.
        c.ellipse(0, r * 0.12f, r * 1.12f + 3, r * 0.26f + 3, Art::Ink);
        c.ellipse(0, r * 0.12f, r * 1.12f, r * 0.26f, velvet);
        c.ellipse(-r * 0.3f, r * 0.04f, r * 0.5f, r * 0.08f, velvetLight);
        c.ellipse(0, r * 0.15f, r * 0.7f, r * 0.13f, Art::Ink);
        c.ellipse(0, r * 0.16f, r * 0.64f, r * 0.1f, Color(0.25f, 0.18f, 0.05f));
        // The tank, behind and above, with his face.
        c.roundRect(-r * 0.72f - 3, -r * 1.55f - 3, r * 1.44f + 6, r * 1.45f + 6, 10, Art::Ink);
        c.gradient(-r * 0.72f, -r * 1.55f, r * 1.44f, r * 1.45f, light, gold);
        c.rect(r * 0.42f, -r * 1.5f, r * 0.25f, r * 1.35f, Color(dark.r, dark.g, dark.b, 0.5f));
        c.rect(-r * 0.62f, -r * 1.5f, r * 0.12f, r * 1.35f, Color(1, 1, 1, 0.5f));
        // The flush lever, gold, with a jewel.
        c.line(-r * 0.7f, -r * 1.25f, -r * 1.0f, -r * 1.12f, 7, Art::Ink);
        c.line(-r * 0.7f, -r * 1.25f, -r * 1.0f, -r * 1.12f, 4, light);
        c.circle(-r * 1.02f, -r * 1.11f, r * 0.07f, Color(0.9f, 0.1f, 0.2f));
        // His face: haughty lids, a monocle on its chain, a twirled moustache and a sneer.
        squadEyes(c, 0, -r * 0.95f, r * 0.15f, r * 0.28f, fear, look);
        if (fear <= 0.2f) c.line(-r * 0.45f, -r * 1.13f, -r * 0.12f, -r * 1.08f, 3, Art::Ink);
        c.ring(r * 0.28f, -r * 0.95f, r * 0.21f, 3, Art::Ink);
        c.ring(r * 0.28f, -r * 0.95f, r * 0.18f, 1.5f, light);
        array<Vec2> chain;
        for (int k = 0; k <= 6; k++) chain.insertLast(Vec2(r * 0.45f + float(k) * r * 0.04f, -r * 0.85f + float(k) * r * 0.08f + sin(float(k) * 0.5f) * 2));
        trace(c, chain, 1.5f, Art::Ink, false);
        for (int side = -1; side <= 1; side += 2)
        {
            float s = float(side);
            c.ellipse(s * r * 0.17f, -r * 0.62f, r * 0.2f, r * 0.07f, Art::Ink);
            c.ring(s * r * 0.38f, -r * 0.68f, r * 0.07f, 3, Art::Ink);
        }
        if (fear > 0.2f) c.ellipse(0, -r * 0.42f, r * 0.1f, r * 0.12f, Art::Ink);
        else c.line(-r * 0.12f, -r * 0.44f, r * 0.15f, -r * 0.48f, 3, Art::Ink);
        // The crown, for a lid.
        array<Vec2> crown = { Vec2(-r * 0.78f, -r * 1.5f), Vec2(-r * 0.82f, -r * 2.1f), Vec2(-r * 0.42f, -r * 1.8f), Vec2(0, -r * 2.3f),
                              Vec2(r * 0.42f, -r * 1.8f), Vec2(r * 0.82f, -r * 2.1f), Vec2(r * 0.78f, -r * 1.5f) };
        trace(c, crown, 6, Art::Ink, true);
        c.polygon(crown, gold);
        c.rect(-r * 0.78f, -r * 1.68f, r * 1.56f, r * 0.16f, dark);
        for (int k = 0; k < 3; k++) c.circle(-r * 0.82f + float(k) * r * 0.82f, -r * 2.12f - (k == 1 ? r * 0.18f : 0.0f), r * 0.07f, light);
        array<Color> gems = { Color(0.9f, 0.1f, 0.2f), Color(0.2f, 0.5f, 1), Color(0.2f, 0.8f, 0.3f) };
        for (int k = 0; k < 3; k++) c.circle(-r * 0.45f + float(k) * r * 0.45f, -r * 1.6f, r * 0.08f, gems[uint(k)]);
        float sp = 0.6f + 0.4f * sin(time * 5);
        Art::sparkle(c, r * 0.6f, -r * 2.05f, r * 0.2f * sp, Art::GoldLight);
    }
}
