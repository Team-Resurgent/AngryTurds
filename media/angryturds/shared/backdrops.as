// The six worlds' backdrops: a bathroom, a festival field, a campsite at night, a sewer, a space station and a golden
// palace. Each is drawn fresh every frame, in world units, behind the play (back) and a little over it (front), only
// as much of it as the camera sees. One light from the top left, one ink, the same as the turds and the Scrubbies.
// Kept calm just above the floor, where the forts stand, and cheap: a few hundred shapes a world.

#include "shared:art.as"

namespace Backdrops
{
    // What the camera sees, set at the start of each call: left, top, width, bottom, the floor, the level's right edge,
    // the time, and the middle of the view across (for things far off that move less).
    float L = 0, T = 0, W = 1280, B = 720, G = 640, R = 1600, Now = 0, Cx = 640;

    // ------------------------------------------------------------------ the calls

    // Draws the world behind everything, in world coordinates (the camera transform is already applied).
    // viewAt, viewSize: the visible rectangle in world units, with some margin. ground: the y of the floor's top surface.
    // right: the level's right edge. time: seconds, for animation.
    void back(Canvas@ c, int world, const Vec2 &in viewAt, const Vec2 &in viewSize, float ground, float right, float time)
    {
        view(viewAt, viewSize, ground, right, time);
        if (world == 2) festival(c);
        else if (world == 3) woods(c);
        else if (world == 4) sewer(c);
        else if (world == 5) station(c);
        else if (world == 6) palace(c);
        else bathroom(c);
        c.blend = BlendAlpha;
    }

    // Drawn over the play, low down and light: tufts, a channel's lip. Never over where things stand and fly.
    void front(Canvas@ c, int world, const Vec2 &in viewAt, const Vec2 &in viewSize, float ground, float right, float time)
    {
        view(viewAt, viewSize, ground, right, time);
        if (world == 2) tufts(c, Color(0.42f, 0.5f, 0.22f), Color(0.6f, 0.68f, 0.3f), 9);
        else if (world == 3) tufts(c, Color(0.05f, 0.1f, 0.07f), Color(0.12f, 0.2f, 0.14f), 12);
        else if (world == 4) sewerFront(c);
        c.blend = BlendAlpha;
    }

    // The colour of the floor's top edge, to match the world.
    Color floorEdge(int world)
    {
        if (world == 2) return Color(0.55f, 0.38f, 0.21f);      // wet mud
        if (world == 3) return Color(0.16f, 0.27f, 0.15f);      // night grass
        if (world == 4) return Color(0.58f, 0.6f, 0.52f);       // the walkway's concrete
        if (world == 5) return Color(0.72f, 0.77f, 0.85f);      // a metal plate's edge
        if (world == 6) return Art::Gold;                       // gilt
        return Color(0.97f, 0.95f, 0.88f);                      // the skirting board
    }

    // A tint for the soft shadows things cast on the floor.
    Color shadowTint(int world)
    {
        if (world == 2) return Color(0.12f, 0.06f, 0.02f, 0.4f);
        if (world == 3) return Color(0, 0.01f, 0.03f, 0.5f);
        if (world == 4) return Color(0.01f, 0.04f, 0.02f, 0.45f);
        if (world == 5) return Color(0.02f, 0.03f, 0.1f, 0.4f);
        if (world == 6) return Color(0.12f, 0.05f, 0.02f, 0.3f);
        return Color(0.02f, 0.05f, 0.08f, 0.35f);
    }

    // ------------------------------------------------------------------ helpers

    void view(const Vec2 &in at, const Vec2 &in size, float ground, float right, float time)
    {
        L = at.x; T = at.y; W = size.x; B = at.y + size.y; G = ground; R = right; Now = time;
        Cx = at.x + size.x * 0.5f;
    }

    // The same number for the same n, 0 to 1.
    float hash(float n)
    {
        float s = sin(n * 127.1f + 311.7f) * 43758.547f;
        return s - floor(s);
    }

    // How far something far off has moved with the camera: 0 is on the wall, 1 is as far as the sky.
    float far(float depth) { return (Cx - 800) * depth; }

    // Which repeats of something every `period`, starting at `offset`, the view can see.
    int firstOf(float period, float offset, float pad) { return int(floor((L - pad - offset) / period)); }
    int lastOf(float period, float offset, float pad) { return int(floor((L + W + pad - offset) / period)); }

    Color tone(const Color &in k, float f) { return Color(min(1.0f, k.r * f), min(1.0f, k.g * f), min(1.0f, k.b * f), k.a); }

    void inkRect(Canvas@ c, float x, float y, float w, float h, const Color &in fill, float e = 3)
    {
        c.rect(x - e, y - e, w + e * 2, h + e * 2, Art::Ink);
        c.rect(x, y, w, h, fill);
    }

    void inkRound(Canvas@ c, float x, float y, float w, float h, float r, const Color &in fill, float e = 3)
    {
        c.roundRect(x - e, y - e, w + e * 2, h + e * 2, r + e, Art::Ink);
        c.roundRect(x, y, w, h, r, fill);
    }

    void inkCircle(Canvas@ c, float x, float y, float r, const Color &in fill, float e = 3)
    {
        c.circle(x, y, r + e, Art::Ink);
        c.circle(x, y, r, fill);
    }

    void tri(Canvas@ c, float ax, float ay, float bx, float by, float cx, float cy, const Color &in k)
    {
        array<Vec2> p = { Vec2(ax, ay), Vec2(bx, by), Vec2(cx, cy) };
        c.polygon(p, k);
    }

    void quad(Canvas@ c, float ax, float ay, float bx, float by, float cx, float cy, float dx, float dy, const Color &in k)
    {
        array<Vec2> p = { Vec2(ax, ay), Vec2(bx, by), Vec2(cx, cy), Vec2(dx, dy) };
        c.polygon(p, k);
    }

    // A rolling skyline across the view: hills, a ridge. Its points every `step`, from a base down to `bottom`.
    void hills(Canvas@ c, float base, float bottom, float depth, float tall, float wave, float seed, const Color &in k)
    {
        float off = far(depth);
        array<Vec2> p;
        float step = max(40.0f, W / 40);
        p.insertLast(Vec2(L - 20, bottom));
        for (float x = L - 20; x < L + W + step + 20; x += step)
        {
            float u = (x - off) * wave;
            p.insertLast(Vec2(x, base - tall * (0.55f + 0.3f * sin(u + seed) + 0.15f * sin(u * 2.7f + seed * 3))));
        }
        p.insertLast(Vec2(L + W + step + 20, bottom));
        c.polygon(p, k);
    }

    // A pine, a stack of three tiers on a stub of trunk.
    void pine(Canvas@ c, float x, float base, float h, float w, const Color &in k)
    {
        c.rect(x - w * 0.06f, base - h * 0.16f, w * 0.12f, h * 0.16f, k);
        array<Vec2> p = {
            Vec2(x, base - h),
            Vec2(x + w * 0.24f, base - h * 0.68f), Vec2(x + w * 0.12f, base - h * 0.68f),
            Vec2(x + w * 0.38f, base - h * 0.4f), Vec2(x + w * 0.2f, base - h * 0.4f),
            Vec2(x + w * 0.5f, base - h * 0.12f), Vec2(x - w * 0.5f, base - h * 0.12f),
            Vec2(x - w * 0.2f, base - h * 0.4f), Vec2(x - w * 0.38f, base - h * 0.4f),
            Vec2(x - w * 0.12f, base - h * 0.68f), Vec2(x - w * 0.24f, base - h * 0.68f) };
        c.polygon(p, k);
    }

    // Tufts of grass along the floor's edge, a few blades each, low enough not to hide anything.
    void tufts(Canvas@ c, const Color &in dark, const Color &in light, float tall)
    {
        int a = firstOf(130, 0, 40), b = lastOf(130, 0, 40);
        for (int k = a; k <= b && k < a + 60; k++)
        {
            float h = hash(float(k) * 3.1f);
            if (h < 0.35f) continue;
            float x = float(k) * 130 + h * 90;
            float s = tall * (0.7f + 0.6f * hash(float(k) * 7.7f));
            float sway = sin(Now * 1.5f + float(k)) * 1.5f;
            c.line(x - 6, G + 3, x - 10 + sway, G - s * 0.7f, 3, dark);
            c.line(x, G + 3, x + 1 + sway, G - s, 3, dark);
            c.line(x + 6, G + 3, x + 11 + sway, G - s * 0.6f, 3, dark);
            c.line(x + 1, G + 1, x + 1.5f + sway, G - s * 0.7f, 1.2f, light);
        }
    }

    // Keep a point within a circle: for shapes that must stay inside a planet's edge.
    Vec2 inside(const Vec2 &in p, const Vec2 &in middle, float r)
    {
        Vec2 d = p - middle;
        float l = d.length();
        return l > r ? middle + d * (r / l) : p;
    }

    // ================================================================== 1: Bathroom Brawl

    // Pale tiles above a teal dado, a cream rail, a window with the light falling in, a towel, a loo roll, a mirror over
    // a basin, a roll-top bath at the far end, a skirting board and a checked lino floor.
    void bathroom(Canvas@ c)
    {
        float top = T, left = L, wide = W;
        float dado = G - 300;
        float tile = 80;
        float x0 = floor(left / tile) * tile;
        // The upper wall, lighter toward the window.
        c.gradient(left, top, wide, dado - top, Color(0.84f, 0.93f, 0.95f), Color(0.74f, 0.87f, 0.9f));
        for (float x = x0; x < left + wide; x += tile)
        {
            c.line(x, top, x, dado, 3, Color(0.62f, 0.76f, 0.81f));
            c.line(x + 3, top, x + 3, dado, 2, Color(1, 1, 1, 0.45f));
        }
        for (float y = dado; y > top; y -= tile)
        {
            c.line(left, y, left + wide, y, 3, Color(0.62f, 0.76f, 0.81f));
            c.line(left, y + 3, left + wide, y + 3, 2, Color(1, 1, 1, 0.45f));
        }
        // The dado: bigger teal tiles, darker, with their own grout.
        c.gradient(left, dado, wide, G - dado, Color(0.38f, 0.66f, 0.72f), Color(0.3f, 0.55f, 0.62f));
        for (float x = floor(left / 100) * 100; x < left + wide; x += 100)
        {
            c.line(x, dado, x, G, 3, Color(0.22f, 0.44f, 0.5f));
            c.line(x + 3, dado, x + 3, G, 2, Color(1, 1, 1, 0.2f));
        }
        for (float y = G - 100; y > dado; y -= 100)
        {
            c.line(left, y, left + wide, y, 3, Color(0.22f, 0.44f, 0.5f));
            c.line(left, y + 3, left + wide, y + 3, 2, Color(1, 1, 1, 0.2f));
        }
        // The rail along the top of the dado.
        c.rect(left, dado - 14, wide, 22, Art::Ink);
        c.rect(left, dado - 11, wide, 16, Color(0.97f, 0.93f, 0.82f));
        c.rect(left, dado - 11, wide, 5, Color(1, 1, 1, 0.7f));
        c.rect(left, dado + 8, wide, 8, Color(0, 0, 0, 0.12f));
        // The window, with sky and a cloud going by, and the light it lets in.
        float wx = 700, wy = G - 620;
        c.blend = BlendAdd;
        array<Vec2> beam = { Vec2(wx + 14, wy + 160), Vec2(wx + 206, wy + 160), Vec2(wx + 520, G), Vec2(wx + 200, G) };
        c.polygon(beam, Color(0.25f, 0.22f, 0.12f, 0.35f));
        c.blend = BlendAlpha;
        c.roundRect(wx - 8, wy - 8, 236, 186, 8, Art::Ink);
        c.roundRect(wx - 4, wy - 4, 228, 178, 6, Color(0.97f, 0.96f, 0.9f));
        c.gradient(wx + 12, wy + 12, 196, 146, Color(0.4f, 0.7f, 0.98f), Color(0.8f, 0.92f, 1));
        float cloud = 70 + sin(Now * 0.25f) * 35;
        c.circle(wx + cloud, wy + 112, 14, White);
        c.circle(wx + cloud + 18, wy + 104, 18, White);
        c.circle(wx + cloud + 36, wy + 113, 13, White);
        c.rect(wx + cloud, wy + 112, 36, 14, White);
        c.rect(wx + 106, wy + 12, 8, 146, Color(0.97f, 0.96f, 0.9f));
        c.rect(wx + 12, wy + 81, 196, 8, Color(0.97f, 0.96f, 0.9f));
        c.line(wx + 30, wy + 30, wx + 60, wy + 20, 4, Color(1, 1, 1, 0.6f));
        c.rect(wx - 16, wy + 168, 252, 14, Art::Ink);
        c.rect(wx - 13, wy + 170, 246, 9, Color(0.97f, 0.96f, 0.9f));
        // A towel on a rail, and a loo roll on its holder, by the sling.
        float tx = 520, ty = G - 420;
        c.rect(tx - 4, ty - 6, 128, 12, Art::Ink);
        c.rect(tx, ty - 3, 120, 6, Color(0.8f, 0.82f, 0.85f));
        array<Vec2> towel = { Vec2(tx + 8, ty), Vec2(tx + 112, ty), Vec2(tx + 116, ty + 130), Vec2(tx + 4, ty + 136) };
        c.polygon(towel, Art::Ink);
        array<Vec2> cloth = { Vec2(tx + 11, ty + 3), Vec2(tx + 109, ty + 3), Vec2(tx + 112, ty + 127), Vec2(tx + 7, ty + 132) };
        c.polygon(cloth, Color(0.95f, 0.45f, 0.45f));
        c.rect(tx + 9, ty + 96, 102, 10, Color(1, 0.85f, 0.85f));
        c.rect(tx + 9, ty + 112, 102, 5, Color(1, 0.85f, 0.85f));
        c.rect(tx + 70, ty + 3, 18, 120, Color(0, 0, 0, 0.08f));
        looRoll(c, 470, G - 215);
        mirror(c, 1090);
        // The floor: a skirting board, then lino in checks, darker further down.
        float deep = max(400.0f, B - G + 20);
        c.rect(left, G, wide, deep, Color(0.2f, 0.3f, 0.36f));
        float sq = 64;
        for (int row = 0; row < 3; row++)
        {
            float y0 = G + float(row) * 30, h = 30;
            for (float x = floor(left / sq) * sq; x < left + wide; x += sq)
                if ((int(floor(x / sq)) + row) % 2 == 0) c.rect(x, y0, sq, h, Color(0.93f, 0.89f, 0.78f));
                else c.rect(x, y0, sq, h, Color(0.32f, 0.5f, 0.58f));
        }
        c.gradient(left, G, wide, 90, Color(0, 0, 0, 0), Color(0.05f, 0.08f, 0.12f, 0.55f));
        c.gradient(left, G + 90, wide, deep - 90, Color(0.05f, 0.08f, 0.12f, 0.55f), Color(0.03f, 0.05f, 0.08f, 0.9f));
        c.rect(left, G - 20, wide, 22, Art::Ink);
        c.rect(left, G - 17, wide, 16, Color(0.97f, 0.95f, 0.88f));
        c.rect(left, G - 17, wide, 4, Color(1, 1, 1, 0.8f));
        c.gradient(left, G + 2, wide, 14, Color(0, 0, 0, 0.3f), Color(0, 0, 0, 0));
        basin(c, 1090);
        bath(c, R - 220);
        // A bath mat under the sling.
        c.roundRect(216, G - 2, 228, 16, 8, Art::Ink);
        c.roundRect(220, G + 1, 220, 10, 5, Color(0.55f, 0.82f, 0.5f));
    }

    // A loo roll holder: a round chrome plate on the wall, an arm out from it, a full roll on the arm showing its
    // cardboard core at the end, and a sheet hanging from the front with a perforation and a curl at the bottom.
    void looRoll(Canvas@ c, float x, float y)
    {
        Color chrome(0.8f, 0.83f, 0.88f), chromeDark(0.55f, 0.6f, 0.66f), paper(0.98f, 0.97f, 0.93f), paperShade(0.86f, 0.85f, 0.8f);
        // The plate and the arm.
        c.ellipse(x + 4, y + 6, 18, 20, Color(0, 0, 0, 0.1f));
        inkCircle(c, x, y, 15, chrome, 3);
        c.circle(x + 3, y + 3, 9, chromeDark);
        c.circle(x - 4, y - 5, 4, Color(1, 1, 1, 0.9f));
        inkRect(c, x + 10, y - 5, 92, 10, chrome, 3);
        c.rect(x + 10, y - 4, 92, 3, Color(1, 1, 1, 0.8f));
        // The roll: a fat cylinder lying along the arm, a soft shadow under it.
        float rx = x + 22, rw = 70, rh = 64;
        c.roundRect(rx + 6, y - rh * 0.5f + 8, rw, rh, 16, Color(0, 0, 0, 0.1f));
        inkRound(c, rx, y - rh * 0.5f, rw, rh, 14, paper, 3);
        c.rect(rx + 4, y + rh * 0.5f - 16, rw - 18, 12, paperShade);
        c.rect(rx + 8, y - rh * 0.5f + 6, rw - 26, 6, Color(1, 1, 1, 1));
        // Its end: a ring of paper round the cardboard core, the arm's cap through it.
        float ex = rx + rw - 8;
        c.ellipse(ex, y, 15, rh * 0.5f + 3, Art::Ink);
        c.ellipse(ex, y, 12, rh * 0.5f, Color(0.93f, 0.91f, 0.86f));
        c.ellipse(ex, y, 6, 13, Color(0.62f, 0.46f, 0.28f));
        c.ellipse(ex + 1, y, 3, 8, Color(0.42f, 0.3f, 0.17f));
        inkCircle(c, ex + 10, y, 5, chrome, 2.5f);
        // The sheet hanging down the front, with a perforation and a curled end.
        float sx = rx + 6, sw = rw - 26, top = y + 6, bottom = y + 82;
        float sway = sin(Now * 1.1f) * 1.5f;
        array<Vec2> sheet = { Vec2(sx, top), Vec2(sx + sw, top), Vec2(sx + sw + 1 + sway, bottom - 14), Vec2(sx + sw - 12 + sway, bottom),
                              Vec2(sx + 2 + sway, bottom - 3) };
        c.polygonLine(sheet, 5, Art::Ink);
        c.polygon(sheet, paper);
        quad(c, sx + sw - 8, top, sx + sw, top, sx + sw + 1 + sway, bottom - 14, sx + sw - 7 + sway, bottom - 12, paperShade);
        for (int k = 0; k < 5; k++) c.line(sx + 3 + float(k) * 8.5f, y + 48, sx + 8 + float(k) * 8.5f, y + 48, 1.5f, Color(0.6f, 0.58f, 0.55f));
        // The corner curling up toward us, its underside showing.
        array<Vec2> curl = { Vec2(sx + sw + 1 + sway, bottom - 14), Vec2(sx + sw - 12 + sway, bottom), Vec2(sx + sw - 16 + sway, bottom - 18) };
        c.polygonLine(curl, 4, Art::Ink);
        c.polygon(curl, paperShade);
        c.line(sx + 6 + sway, bottom - 8, sx + sw - 20 + sway, bottom - 7, 1.5f, Color(0.75f, 0.73f, 0.7f));
    }

    // An oval mirror over a little shelf of bottles.
    void mirror(Canvas@ c, float x)
    {
        float y = G - 478;
        c.ellipse(x + 6, y + 8, 84, 104, Color(0, 0, 0, 0.1f));
        c.ellipse(x, y, 84, 106, Art::Ink);
        c.ellipse(x, y, 80, 102, Color(0.97f, 0.93f, 0.82f));
        c.ellipse(x, y, 68, 90, Color(0.55f, 0.66f, 0.7f));
        c.ellipse(x, y, 64, 86, Color(0.8f, 0.92f, 0.95f));
        c.ellipse(x + 10, y + 12, 50, 70, Color(0.7f, 0.85f, 0.9f));
        c.line(x - 34, y - 22, x - 6, y - 58, 6, Color(1, 1, 1, 0.7f));
        c.line(x - 30, y + 2, x + 6, y - 44, 3, Color(1, 1, 1, 0.5f));
        c.circle(x, y - 102, 7, Art::Ink);
        c.circle(x, y - 102, 4, Color(0.8f, 0.82f, 0.85f));
        // The shelf, and what is on it.
        float s = G - 350;
        inkRect(c, x - 86, s, 172, 9, Color(0.97f, 0.93f, 0.82f));
        inkRound(c, x - 70, s - 46, 22, 46, 6, Color(0.95f, 0.55f, 0.7f), 2.5f);
        inkRound(c, x - 66, s - 56, 14, 10, 3, Color(0.9f, 0.9f, 0.92f), 2.5f);
        c.rect(x - 66, s - 40, 4, 30, Color(1, 1, 1, 0.4f));
        inkRound(c, x - 38, s - 34, 26, 34, 8, Color(0.55f, 0.82f, 0.55f), 2.5f);
        c.rect(x - 34, s - 28, 4, 20, Color(1, 1, 1, 0.4f));
        // A cup with a toothbrush in it.
        c.line(x + 46, s - 30, x + 56, s - 66, 5, Art::Ink);
        c.line(x + 46, s - 30, x + 56, s - 66, 2.5f, Color(0.35f, 0.55f, 0.95f));
        c.roundRect(x + 50, s - 72, 12, 8, 3, White);
        inkRound(c, x + 30, s - 32, 30, 32, 5, Color(1, 0.85f, 0.4f), 2.5f);
        c.rect(x + 34, s - 28, 5, 24, Color(1, 1, 1, 0.45f));
    }

    // A basin on its pedestal, with a tap and two knobs.
    void basin(Canvas@ c, float x)
    {
        Color white(0.98f, 0.98f, 0.97f), shade(0.82f, 0.85f, 0.88f), edge(0.55f, 0.6f, 0.66f);
        array<Vec2> foot = { Vec2(x - 22, G - 200), Vec2(x + 22, G - 200), Vec2(x + 36, G), Vec2(x - 36, G) };
        c.polygon(foot, white);
        quad(c, x + 6, G - 200, x + 22, G - 200, x + 36, G, x + 14, G, shade);
        c.polygonLine(foot, 3, edge);
        array<Vec2> bowl = { Vec2(x - 92, G - 252), Vec2(x + 92, G - 252), Vec2(x + 78, G - 220), Vec2(x + 44, G - 196),
                             Vec2(x - 44, G - 196), Vec2(x - 78, G - 220) };
        c.polygon(bowl, white);
        quad(c, x + 30, G - 252, x + 92, G - 252, x + 78, G - 220, x + 34, G - 200, shade);
        c.polygonLine(bowl, 3, edge);
        c.line(x - 60, G - 236, x - 30, G - 210, 5, White);
        c.roundRect(x - 100, G - 266, 200, 16, 8, edge);
        c.roundRect(x - 98, G - 264, 196, 12, 6, white);
        // The tap and its knobs, in chrome.
        Color chrome(0.78f, 0.8f, 0.84f);
        c.rect(x - 8, G - 304, 16, 40, edge);
        c.rect(x - 6, G - 302, 12, 38, chrome);
        c.roundRect(x - 8, G - 310, 40, 12, 6, edge);
        c.roundRect(x - 6, G - 308, 36, 8, 4, chrome);
        c.circle(x - 36, G - 276, 10, edge);
        c.circle(x - 36, G - 276, 8, Color(0.9f, 0.4f, 0.4f));
        c.circle(x + 36, G - 276, 10, edge);
        c.circle(x + 36, G - 276, 8, Color(0.45f, 0.65f, 0.95f));
        c.line(x - 4, G - 296, x - 4, G - 270, 2, Color(1, 1, 1, 0.8f));
        // A drip.
        float d = Now * 0.7f - floor(Now * 0.7f);
        if (d < 0.6f) c.circle(x + 26, G - 296 + d * 50, 3, Color(0.6f, 0.85f, 1, 1 - d));
    }

    // A roll-top bath on gold claw feet, full of bubbles, with a duck.
    void bath(Canvas@ c, float x)
    {
        if (x > L + W + 40 || x + 520 < L) return;
        Color white(0.98f, 0.98f, 0.97f), shade(0.84f, 0.87f, 0.9f), edge(0.55f, 0.6f, 0.66f);
        float rim = G - 215;
        // The taps, on the wall at the far end.
        c.rect(x + 410, rim - 86, 14, 80, edge);
        c.rect(x + 412, rim - 84, 10, 78, Color(0.8f, 0.82f, 0.86f));
        c.roundRect(x + 360, rim - 92, 64, 14, 7, edge);
        c.roundRect(x + 362, rim - 90, 60, 10, 5, Color(0.8f, 0.82f, 0.86f));
        c.circle(x + 438, rim - 74, 9, edge);
        c.circle(x + 438, rim - 74, 7, Color(0.9f, 0.4f, 0.4f));
        // The feet.
        for (int k = 0; k < 2; k++)
        {
            float fx = k == 0 ? x + 84 : x + 386;
            c.roundRect(fx - 12, rim + 128, 24, 70, 10, Art::GoldDark);
            c.roundRect(fx - 9, rim + 130, 18, 66, 8, Art::Gold);
            c.ellipse(fx, G - 7, 20, 9, Art::GoldDark);
            c.ellipse(fx, G - 8, 17, 7, Art::Gold);
            c.line(fx - 4, rim + 136, fx - 4, rim + 180, 3, Art::GoldLight);
        }
        // The tub, and its shade underneath.
        array<Vec2> tub = { Vec2(x, rim), Vec2(x + 470, rim), Vec2(x + 464, rim + 58), Vec2(x + 444, rim + 112), Vec2(x + 404, rim + 146),
                            Vec2(x + 66, rim + 146), Vec2(x + 26, rim + 112), Vec2(x + 6, rim + 58) };
        c.polygon(tub, white);
        array<Vec2> under = { Vec2(x + 20, rim + 96), Vec2(x + 450, rim + 96), Vec2(x + 444, rim + 112), Vec2(x + 404, rim + 146),
                              Vec2(x + 66, rim + 146), Vec2(x + 26, rim + 112) };
        c.polygon(under, shade);
        c.polygonLine(tub, 3, edge);
        c.line(x + 40, rim + 30, x + 50, rim + 80, 6, White);
        c.line(x + 60, rim + 26, x + 62, rim + 44, 3, White);
        // The bubbles, over the rim.
        for (int k = 0; k < 11; k++)
        {
            float bx = x + 30 + float(k) * 41, r = 16 + hash(float(k) * 5.3f) * 10;
            c.circle(bx, rim - 6 - hash(float(k) * 2.1f) * 8, r + 2.5f, edge);
        }
        for (int k = 0; k < 11; k++)
        {
            float bx = x + 30 + float(k) * 41, r = 16 + hash(float(k) * 5.3f) * 10;
            float by = rim - 6 - hash(float(k) * 2.1f) * 8;
            c.circle(bx, by, r, white);
            c.circle(bx - r * 0.35f, by - r * 0.35f, r * 0.25f, Color(0.85f, 0.95f, 1));
        }
        // The roll of the rim.
        c.roundRect(x - 10, rim - 10, 490, 22, 11, edge);
        c.roundRect(x - 8, rim - 8, 486, 18, 9, white);
        c.line(x + 4, rim - 3, x + 466, rim - 3, 3, White);
        // The duck, bobbing.
        float dx = x + 150, dy = rim - 34 + sin(Now * 2) * 3;
        c.ellipse(dx, dy, 30, 20, Art::Ink);
        c.circle(dx + 18, dy - 22, 16, Art::Ink);
        c.ellipse(dx, dy, 27, 17, Color(1, 0.86f, 0.2f));
        c.circle(dx + 18, dy - 22, 13, Color(1, 0.86f, 0.2f));
        tri(c, dx + 28, dy - 26, dx + 46, dy - 20, dx + 28, dy - 16, Color(1, 0.5f, 0.1f));
        c.circle(dx + 22, dy - 26, 3, Art::Ink);
        c.ellipse(dx - 6, dy - 6, 12, 6, Color(1, 0.95f, 0.6f));
        c.ellipse(dx - 22, dy - 8, 8, 4, Color(1, 0.75f, 0.1f));
    }

    // ================================================================== 2: Festival Portaloo Mayhem

    // Late afternoon at a muddy festival: a peach sky, a low sun, hills, a stage with its lights and speakers far back,
    // the crowd, a row of portaloos and their queue, flagpoles with bunting between them, and mud with puddles.
    void festival(Canvas@ c)
    {
        float H = G - 250;
        // The sky, warmer toward the hills.
        Color high(0.38f, 0.44f, 0.78f), mid(0.95f, 0.62f, 0.62f), low(1, 0.82f, 0.52f);
        if (T < G - 720) c.rect(L, T, W, G - 720 - T, high);
        c.gradient(L, G - 720, W, 330, high, mid);
        c.gradient(L, G - 390, W, 150, mid, low);
        // The sun, low, and its warmth.
        float sx = 1150 + far(0.85f), sy = H - 150;
        c.blend = BlendAdd;
        c.radial(sx, sy, 340, 260, Color(0.45f, 0.28f, 0.1f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        c.circle(sx, sy, 62, Color(1, 0.88f, 0.6f, 0.5f));
        c.circle(sx, sy, 54, Color(1, 0.93f, 0.66f));
        // Long flat clouds, drifting.
        for (int k = 0; k < 4; k++)
        {
            float cx = wrapAround(float(k) * 520 + Now * (8 + float(k) * 2) + far(0.8f), 2080) + L - 300;
            float cy = G - 640 + float(k % 2) * 70 + float(k) * 12;
            cloud(c, cx, cy, 0.8f + 0.25f * float(k % 3), Color(1, 0.86f, 0.8f, 0.92f), Color(0.93f, 0.66f, 0.7f, 0.92f));
        }
        // Hills, the far ones bluer.
        hills(c, H - 70, H + 30, 0.6f, 120, 0.0035f, 1.3f, Color(0.66f, 0.52f, 0.66f));
        hills(c, H - 10, H + 30, 0.35f, 70, 0.006f, 4.1f, Color(0.5f, 0.56f, 0.42f));
        // The stage, far back, and the crowd in front of it.
        stage(c, 1080 + far(0.2f), H + 8);
        // The field, from far to near.
        c.gradient(L, H + 20, W, G - H - 20, Color(0.56f, 0.62f, 0.34f), Color(0.45f, 0.45f, 0.24f));
        // A trampled, muddy track across it.
        c.gradient(L, G - 135, W, 30, Color(0.47f, 0.4f, 0.24f, 0), Color(0.47f, 0.38f, 0.22f, 0.5f));
        crowd(c, 1080 + far(0.2f), H + 34);
        // Portaloos, in a row, and the queue for them.
        for (int k = 0; k < 6; k++) portaloo(c, 380 + float(k) * 76, G - 140, k);
        queue(c, 360, G - 136);
        // Flagpoles, and bunting strung between them.
        // Every 700, clear of the stage either side.
        int a = firstOf(700, 30, 300), b = lastOf(700, 30, 300);
        for (int k = a; k <= b && k < a + 12; k++)
        {
            float x0 = 30 + float(k) * 700, x1 = x0 + 700;
            bunting(c, x0, G - 632, x1, G - 626, 72, float(k));
        }
        for (int k = a; k <= b + 1 && k < a + 13; k++) flagpole(c, 30 + float(k) * 700, G - 110, G - 640, k);
        // The mud.
        mud(c);
    }

    float wrapAround(float x, float span)
    {
        return x - floor(x / span) * span;
    }

    // A flat-bottomed cartoon cloud.
    void cloud(Canvas@ c, float x, float y, float s, const Color &in light, const Color &in shade)
    {
        c.roundRect(x - 70 * s, y - 4 * s, 150 * s, 26 * s, 13 * s, shade);
        c.circle(x - 30 * s, y, 26 * s, light);
        c.circle(x + 10 * s, y - 12 * s, 34 * s, light);
        c.circle(x + 48 * s, y + 2 * s, 22 * s, light);
        c.roundRect(x - 70 * s, y - 4 * s, 146 * s, 20 * s, 10 * s, light);
    }

    void stage(Canvas@ c, float x, float base)
    {
        if (x + 420 < L || x - 420 > L + W) return;
        Color frame(0.24f, 0.2f, 0.3f), deck(0.3f, 0.24f, 0.36f), haze(0.42f, 0.34f, 0.46f);
        float top = base - 250;
        // The screen at the back, pulsing.
        float beat = 0.5f + 0.5f * sin(Now * 7.5f);
        c.gradient(x - 170, top + 50, 340, 150, Color(0.85f, 0.35f + 0.15f * beat, 0.65f), Color(0.45f, 0.25f, 0.75f));
        Art::sunburst(c, x, top + 125, 70, 10, Now * 20, Color(1, 0.8f, 0.4f, 0.35f), Color(0, 0, 0, 0));
        // The towers and the arched roof.
        for (int s = -1; s <= 1; s += 2)
        {
            float tx = x + float(s) * 200;
            c.rect(tx - 10, top + 10, 20, base - top - 10, frame);
            for (int k = 0; k < 6; k++)
            {
                float y = top + 30 + float(k) * 36;
                c.line(tx - 8, y, tx + 8, y + 34, 2, haze);
                c.line(tx + 8, y, tx - 8, y + 34, 2, haze);
            }
        }
        array<Vec2> roof;
        for (int k = 0; k <= 12; k++)
        {
            float u = float(k) / 12;
            roof.insertLast(Vec2(x - 230 + u * 460, top + 26 - sin(u * 3.14159f) * 46));
        }
        for (int k = 12; k >= 0; k--)
        {
            float u = float(k) / 12;
            roof.insertLast(Vec2(x - 230 + u * 460, top + 50 - sin(u * 3.14159f) * 30));
        }
        c.polygon(roof, frame);
        // The deck.
        c.rect(x - 230, base - 56, 460, 56, deck);
        c.rect(x - 230, base - 56, 460, 6, haze);
        // The band: three little figures rocking out.
        for (int k = -1; k <= 1; k++)
        {
            float bx = x + float(k) * 70, hop = abs(sin(Now * 7.5f + float(k))) * 5;
            c.roundRect(bx - 9, base - 100 - hop, 18, 44, 8, frame);
            c.circle(bx, base - 108 - hop, 9, frame);
        }
        // Speaker stacks.
        for (int s = -1; s <= 1; s += 2)
        {
            float sx = x + float(s) * 262;
            for (int k = 0; k < 3; k++)
            {
                float y = base - 56 - float(k) * 52;
                c.rect(sx - 34, y - 50, 68, 50, Color(0.16f, 0.13f, 0.2f));
                c.circle(sx, y - 25, 17, haze);
                c.circle(sx, y - 25, 8 + beat * 2, Color(0.2f, 0.16f, 0.25f));
            }
        }
        // The lighting rig: a bar of lamps, and their beams swinging over the crowd.
        c.rect(x - 180, top + 40, 360, 8, frame);
        c.blend = BlendAdd;
        for (int k = 0; k < 6; k++)
        {
            float lx = x - 150 + float(k) * 60, ly = top + 48;
            float turn = sin(Now * 0.9f + float(k) * 1.1f) * 0.45f;
            Color hue = k % 3 == 0 ? Color(0.35f, 0.15f, 0.3f) : k % 3 == 1 ? Color(0.3f, 0.25f, 0.08f) : Color(0.1f, 0.22f, 0.35f);
            float len = 260;
            float ex = lx + sin(turn) * len, ey = ly + cos(turn) * len;
            float sx2 = cos(turn) * 40, sy2 = -sin(turn) * 40;
            tri(c, lx, ly, ex - sx2, ey - sy2, ex + sx2, ey + sy2, Color(hue.r, hue.g, hue.b, 0.6f));
            c.circle(lx, ly, 6, Color(hue.r * 2.5f, hue.g * 2.5f, hue.b * 2.5f));
        }
        c.blend = BlendAlpha;
        // The banner over it all.
        Art::letters(c, "PLOPSTOCK", x, top - 12, 30, Color(1, 0.8f, 0.3f), Color(1, 1, 0.8f), Color(0.24f, 0.18f, 0.3f), AlignCenter);
    }

    // The crowd at the stage: heads and shoulders, bobbing to the beat, some with arms in the air.
    void crowd(Canvas@ c, float x, float base)
    {
        Color k(0.36f, 0.27f, 0.4f), k2(0.3f, 0.22f, 0.34f);
        for (int i = 0; i < 40; i++)
        {
            float px = x - 420 + float(i) * 21 + hash(float(i)) * 8;
            if (px < L - 30 || px > L + W + 30) continue;
            float hop = abs(sin(Now * 7.5f + float(i) * 1.7f)) * 4 * (hash(float(i) * 2.3f) > 0.4f ? 1.0f : 0.0f);
            float tall = 34 + hash(float(i) * 4.1f) * 10;
            Color tint = i % 2 == 0 ? k : k2;
            if (hash(float(i) * 9.7f) > 0.7f)
            {
                float wave = sin(Now * 3 + float(i)) * 6;
                c.line(px - 5, base - tall + 10 - hop, px - 12 + wave, base - tall - 16 - hop, 4, tint);
                c.line(px + 5, base - tall + 10 - hop, px + 12 + wave, base - tall - 16 - hop, 4, tint);
            }
            c.roundRect(px - 10, base - tall + 8 - hop, 20, tall, 8, tint);
            c.circle(px, base - tall - hop, 8, tint);
        }
    }

    // A portaloo: a plastic cubicle with a domed roof, a door with a crescent vent, and an in-use sign.
    void portaloo(Canvas@ c, float x, float base, int which)
    {
        if (x + 40 < L || x - 40 > L + W) return;
        bool blue = which % 3 != 1;
        Color body = blue ? Color(0.34f, 0.58f, 0.86f) : Color(0.38f, 0.72f, 0.48f);
        Color dark = tone(body, 0.72f), light = tone(body, 1.25f);
        Color edge(0.22f, 0.18f, 0.26f);
        float w = 62, h = 124, x0 = x - w * 0.5f;
        c.ellipse(x, base, 40, 6, Color(0.2f, 0.12f, 0.05f, 0.3f));
        c.roundRect(x0 - 3, base - h - 3, w + 6, h + 6, 6, edge);
        c.rect(x0, base - h, w, h, body);
        c.rect(x0 + w - 12, base - h, 12, h, dark);
        // The roof.
        c.roundRect(x0 - 6, base - h - 16, w + 12, 20, 9, edge);
        c.roundRect(x0 - 3, base - h - 13, w + 6, 14, 7, light);
        c.rect(x0 + 2, base - h - 10, w - 4, 3, Color(1, 1, 1, 0.4f));
        // The door, a little ajar on one, banging in the wind.
        float swing = which == 2 ? 3 + sin(Now * 2.2f) * 3 : 0.0f;
        c.rect(x0 + 7 - swing, base - h + 12, w - 20 + swing, h - 14, Color(0.18f, 0.14f, 0.2f));
        c.rect(x0 + 7, base - h + 12, w - 20 - swing, h - 14, light);
        c.rect(x0 + 9, base - h + 14, 4, h - 18, Color(1, 1, 1, 0.3f));
        // The crescent vent.
        float vx = x - 4, vy = base - h + 32;
        c.circle(vx, vy, 9, edge);
        c.circle(vx + 4, vy - 2, 8, light);
        // The in-use sign and handle.
        bool engaged = which % 2 == 0;
        c.rect(x + 8, base - h * 0.5f - 18, 10, 6, engaged ? Color(0.9f, 0.25f, 0.2f) : Color(0.3f, 0.85f, 0.35f));
        c.roundRect(x + 10, base - h * 0.5f - 6, 6, 18, 3, edge);
    }

    // People waiting, shifting from foot to foot.
    void queue(Canvas@ c, float x, float base)
    {
        Color k(0.4f, 0.3f, 0.42f);
        for (int i = 0; i < 4; i++)
        {
            float px = x - float(i) * 30, tall = 52 + hash(float(i) * 3.3f) * 14;
            float shift = sin(Now * (3 + float(i)) + float(i)) * 2;
            c.roundRect(px - 11 + shift, base - tall, 22, tall - 14, 9, k);
            c.rect(px - 8 + shift, base - 16, 6, 16, k);
            c.rect(px + 2 + shift, base - 16, 6, 16, k);
            c.circle(px + shift, base - tall - 8, 10, k);
            if (i == 1) c.line(px + 8 + shift, base - tall + 8, px + 16, base - tall + 30, 5, k);    // hand on hip
        }
    }

    // A pole with a flag flapping at the top.
    void flagpole(Canvas@ c, float x, float base, float top, int which)
    {
        if (x + 120 < L || x - 20 > L + W) return;
        c.rect(x - 5, top, 10, base - top, Art::Ink);
        c.rect(x - 3, top, 6, base - top, Color(0.75f, 0.58f, 0.38f));
        c.line(x - 1, top, x - 1, base, 1.5f, Color(0.9f, 0.75f, 0.55f));
        c.circle(x, top - 4, 7, Art::Ink);
        c.circle(x, top - 4, 5, Art::Gold);
        // The flag: a wave runs along it.
        Color colors_0(0.92f, 0.25f, 0.3f), colors_1(1, 0.78f, 0.2f), colors_2(0.3f, 0.6f, 0.95f);
        Color flag = which % 3 == 0 ? colors_0 : which % 3 == 1 ? colors_1 : colors_2;
        array<Vec2> f;
        for (int k = 0; k <= 6; k++)
        {
            float u = float(k) / 6;
            f.insertLast(Vec2(x + 3 + u * 90, top + 4 + sin(Now * 5 - u * 5 + float(which)) * 7 * u));
        }
        for (int k = 6; k >= 0; k--)
        {
            float u = float(k) / 6;
            f.insertLast(Vec2(x + 3 + u * 90, top + 54 - u * 6 + sin(Now * 5 - u * 5 + float(which)) * 7 * u));
        }
        c.polygonLine(f, 4, Art::Ink);
        c.polygon(f, flag);
        // A stripe across the flag, along the wave.
        array<Vec2> s;
        for (int k = 0; k <= 6; k++)
        {
            float u = float(k) / 6;
            s.insertLast(Vec2(x + 3 + u * 90, top + 27 - u * 3 + sin(Now * 5 - u * 5 + float(which)) * 7 * u));
        }
        c.polyline(s, 8, Color(1, 1, 1, 0.75f));
    }

    // Bunting: a dipping string with flags along it, swaying.
    void bunting(Canvas@ c, float x0, float y0, float x1, float y1, float sag, float seed)
    {
        if (x1 < L - 20 || x0 > L + W + 20) return;
        float sway = sin(Now * 1.3f + seed) * 6;
        array<Vec2> line;
        for (int k = 0; k <= 10; k++)
        {
            float u = float(k) / 10;
            line.insertLast(Vec2(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u + sin(u * 3.14159f) * (sag + sway)));
        }
        c.polyline(line, 3, Art::Ink);
        for (int k = 1; k < 20; k++)
        {
            float u = float(k) / 20;
            float x = x0 + (x1 - x0) * u;
            if (x < L - 30 || x > L + W + 30) continue;
            float y = y0 + (y1 - y0) * u + sin(u * 3.14159f) * (sag + sway);
            float flap = sin(Now * 4 + float(k) * 0.8f + seed) * 4;
            int hue = (k + int(seed)) % 5;
            Color f = hue == 0 ? Color(0.92f, 0.25f, 0.3f) : hue == 1 ? Color(1, 0.78f, 0.2f) : hue == 2 ? Color(0.3f, 0.65f, 0.95f)
                    : hue == 3 ? Color(0.45f, 0.8f, 0.4f) : Color(1, 0.55f, 0.75f);
            tri(c, x - 15, y - 1, x + 15, y - 1, x + flap, y + 34, Art::Ink);
            tri(c, x - 11, y + 1, x + 11, y + 1, x + flap * 0.95f, y + 28, f);
            c.line(x - 7, y + 4, x + 1, y + 4, 2, Color(1, 1, 1, 0.5f));
        }
    }

    // Mud: a wet lip at the floor's edge, darker underneath, with puddles holding the sky and boot prints.
    void mud(Canvas@ c)
    {
        float deep = max(400.0f, B - G + 20);
        c.gradient(L, G, W, deep, Color(0.4f, 0.26f, 0.14f), Color(0.2f, 0.12f, 0.06f));
        // The lip, lumpy.
        array<Vec2> lip;
        lip.insertLast(Vec2(L - 10, G + 16));
        float step = max(30.0f, W / 60);
        for (float x = floor(L / step) * step - step; x < L + W + step; x += step)
            lip.insertLast(Vec2(x, G - 1 + sin(x * 0.07f) * 2 + hash(floor(x / step)) * 2));
        lip.insertLast(Vec2(L + W + 10, G + 16));
        c.polygon(lip, Color(0.52f, 0.35f, 0.19f));
        array<Vec2> top;
        for (uint i = 1; i + 1 < lip.length(); i++) top.insertLast(lip[i]);
        c.polyline(top, 3, Art::Ink);
        array<Vec2> shine;
        for (uint i = 0; i < top.length(); i++) shine.insertLast(top[i] + Vec2(0, 4));
        c.polyline(shine, 2, Color(0.72f, 0.54f, 0.34f));
        c.gradient(L, G + 14, W, 16, Color(0, 0, 0, 0.25f), Color(0, 0, 0, 0));
        // Puddles and boot prints, a few to each stretch.
        int a = firstOf(260, 0, 120), b = lastOf(260, 0, 120);
        for (int k = a; k <= b && k < a + 40; k++)
        {
            float x = float(k) * 260;
            float h = hash(float(k) * 1.7f);
            if (h > 0.45f)
            {
                float px = x + 60 + h * 80, py = G + 46 + hash(float(k) * 2.9f) * 30, rx = 50 + h * 40;
                c.ellipse(px, py, rx + 4, 13, Color(0.25f, 0.15f, 0.07f));
                c.ellipse(px, py + 1, rx, 10, Color(0.7f, 0.58f, 0.68f));
                c.ellipse(px - rx * 0.1f, py + 3, rx * 0.8f, 6, Color(0.9f, 0.7f, 0.6f));
                float glint = sin(Now * 2 + float(k)) * 6;
                c.line(px - rx * 0.5f + glint, py - 3, px - rx * 0.2f + glint, py - 3, 2.5f, Color(1, 1, 1, 0.7f));
            }
            for (int p = 0; p < 3; p++)
            {
                float bx = x + hash(float(k) * 5.1f + float(p)) * 240, by = G + 30 + hash(float(k) * 8.3f + float(p)) * 90;
                c.push();
                c.translate(bx, by);
                c.rotate(-20 + hash(float(k) + float(p) * 3.7f) * 40);
                c.roundRect(-14, -6, 20, 12, 6, Color(0.24f, 0.14f, 0.07f, 0.8f));
                c.roundRect(9, -5, 9, 10, 4, Color(0.24f, 0.14f, 0.07f, 0.8f));
                c.pop();
            }
        }
        c.gradient(L, G + 140, W, max(0.0f, deep - 140), Color(0, 0, 0, 0), Color(0.05f, 0.02f, 0, 0.5f));
    }

    // ================================================================== 3: Do It In The Woods

    // A campsite at night: stars and a moon, ranks of pines from far to near, a lake with the moon on it, tents, a
    // campfire, a long-drop with a moon on its door, and fireflies.
    void woods(Canvas@ c)
    {
        float H = G - 230;
        // The sky.
        Color high(0.03f, 0.04f, 0.13f), low(0.12f, 0.17f, 0.36f);
        if (T < G - 760) c.rect(L, T, W, G - 760 - T, high);
        c.gradient(L, G - 760, W, H - (G - 760) + 10, high, low);
        // Stars: fixed to the sky, so they stay put as the camera moves.
        float s = W / 1440;
        for (int k = 0; k < 70; k++)
        {
            float sx = L + hash(float(k) * 3.7f) * W, sy = T + hash(float(k) * 9.1f) * (H - 60 - T);
            float tw = 0.5f + 0.5f * sin(Now * (1.5f + hash(float(k)) * 3) + float(k));
            float r = (1 + hash(float(k) * 5.5f) * 1.8f) * s;
            if (k % 9 == 0) Art::sparkle(c, sx, sy, r * 3.5f * (0.6f + 0.4f * tw), Color(1, 0.97f, 0.85f, 0.5f + 0.5f * tw));
            else c.circle(sx, sy, r, Color(0.9f, 0.92f, 1, 0.35f + 0.6f * tw));
        }
        // The moon, and its glow.
        float mx = L + W * 0.74f, my = T + (H - T) * 0.28f;
        c.blend = BlendAdd;
        c.radial(mx, my, 220 * s, 220 * s, Color(0.2f, 0.22f, 0.3f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        float mr = 48 * s;
        inkCircle(c, mx, my, mr, Color(0.98f, 0.95f, 0.8f), 3 * s);
        c.circle(mx + mr * 0.25f, my + mr * 0.2f, mr * 0.75f, Color(0.92f, 0.88f, 0.72f));
        c.circle(mx - mr * 0.3f, my - mr * 0.25f, mr * 0.2f, Color(0.85f, 0.8f, 0.65f));
        c.circle(mx + mr * 0.35f, my + mr * 0.1f, mr * 0.14f, Color(0.85f, 0.8f, 0.65f));
        c.circle(mx - mr * 0.05f, my + mr * 0.45f, mr * 0.11f, Color(0.85f, 0.8f, 0.65f));
        c.arc(mx, my, mr * 0.8f, 3 * s, 200, 250, Color(1, 1, 1, 0.8f));
        // Far mountains, then the far ranks of pines.
        hills(c, H - 60, H + 10, 0.7f, 130, 0.004f, 2.0f, Color(0.09f, 0.12f, 0.26f));
        treeRow(c, H + 4, 0.5f, 44, 120, 0.4f, Color(0.08f, 0.12f, 0.24f));
        treeRow(c, H + 12, 0.35f, 58, 150, 0.6f, Color(0.06f, 0.09f, 0.19f));
        // The lake, with the moon in it.
        c.gradient(L, H + 10, W, 44, Color(0.13f, 0.19f, 0.38f), Color(0.07f, 0.1f, 0.22f));
        c.blend = BlendAdd;
        float rx = mx - far(0.0f) * 0;
        for (int k = 0; k < 7; k++)
        {
            float y = H + 15 + float(k) * 5.5f;
            float wob = sin(Now * 2 + float(k) * 1.9f) * 8;
            float half = (64 - float(k) * 6) * (0.7f + 0.3f * sin(Now * 1.3f + float(k)));
            c.line(rx - half + wob, y, rx + half + wob, y, 3, Color(0.45f, 0.42f, 0.3f, 1));
        }
        for (int k = 0; k < 10; k++)
        {
            float gx = L + hash(float(k) * 6.1f) * W, gy = H + 16 + hash(float(k) * 2.2f) * 34;
            float on = max(0.0f, sin(Now * 1.7f + float(k) * 2.4f));
            c.line(gx - 8, gy, gx + 8, gy, 2, Color(0.25f * on, 0.3f * on, 0.45f * on, 1));
        }
        c.blend = BlendAlpha;
        // The near bank, rising to the floor.
        c.gradient(L, H + 52, W, G - H - 52, Color(0.07f, 0.12f, 0.13f), Color(0.08f, 0.14f, 0.11f));
        c.rect(L, H + 52, W, 4, Color(0.12f, 0.2f, 0.2f));
        // Nearer pines, in clumps that leave the middle clear.
        treeRow(c, H + 60, 0.15f, 120, 300, 0.75f, Color(0.04f, 0.07f, 0.12f));
        // The camp.
        tent(c, 430, G - 120, 1.0f, Color(0.78f, 0.36f, 0.14f), true);
        campfire(c, 640, G - 110);
        tent(c, R - 330, G - 140, 0.8f, Color(0.35f, 0.65f, 0.45f), false);
        outhouse(c, R + 60, G - 116);
        // Fireflies.
        c.blend = BlendAdd;
        for (int k = 0; k < 16; k++)
        {
            float fx = L + hash(float(k) * 4.4f) * W + sin(Now * 0.5f + float(k)) * 60;
            float fy = G - 60 - hash(float(k) * 7.3f) * 300 + sin(Now * 0.8f + float(k) * 2) * 30;
            float on = clamp(sin(Now * 2.2f + float(k) * 1.3f) * 1.5f, 0, 1);
            if (on <= 0) continue;
            c.radial(fx, fy, 14, 14, Color(0.4f * on, 0.55f * on, 0.1f * on, 1), Color(0, 0, 0, 1));
            c.circle(fx, fy, 2.2f, Color(0.9f * on, 1 * on, 0.5f * on, 1));
        }
        c.blend = BlendAlpha;
        // The floor: dark earth under a mossy edge.
        float deep = max(400.0f, B - G + 20);
        c.gradient(L, G, W, deep, Color(0.12f, 0.1f, 0.08f), Color(0.04f, 0.03f, 0.03f));
        c.rect(L, G - 3, W, 6, Art::Ink);
        c.rect(L, G - 1, W, 12, Color(0.16f, 0.27f, 0.15f));
        c.rect(L, G - 1, W, 3, Color(0.25f, 0.4f, 0.22f));
        c.gradient(L, G + 11, W, 18, Color(0, 0, 0, 0.35f), Color(0, 0, 0, 0));
        // Stones and roots in the earth.
        int a = firstOf(220, 0, 60), b = lastOf(220, 0, 60);
        for (int k = a; k <= b && k < a + 40; k++)
        {
            float x = float(k) * 220 + hash(float(k)) * 150, y = G + 40 + hash(float(k) * 3.3f) * 80;
            c.ellipse(x, y, 16 + hash(float(k) * 1.1f) * 14, 8, Color(0.2f, 0.18f, 0.17f));
            c.ellipse(x - 4, y - 3, 8, 3, Color(0.3f, 0.28f, 0.26f));
        }
        // Huge dark trunks at the very edges, framing it.
        pine(c, -260, G + 10, 760, 300, Color(0.02f, 0.04f, 0.06f));
        pine(c, R + 380, G + 10, 800, 320, Color(0.02f, 0.04f, 0.06f));
    }

    // A rank of pines across the view, each a little different, with gaps; `gaps` of them are left out.
    void treeRow(Canvas@ c, float base, float depth, float spacing, float tall, float gaps, const Color &in k)
    {
        float off = far(depth);
        int a = firstOf(spacing, off, tall), b = lastOf(spacing, off, tall);
        for (int i = a; i <= b && i < a + 80; i++)
        {
            float h = hash(float(i) * 1.3f + spacing);
            if (gaps > 0.5f)
            {
                // Clumps: trees only where a slow wave is up, never over the middle of the field.
                float clump = sin(float(i) * 0.55f + spacing);
                if (clump < 0.2f) continue;
                float x = off + float(i) * spacing;
                if (x > 820 && x < R - 380) continue;
            }
            else if (h < gaps * 0.5f) continue;
            float x = off + float(i) * spacing + (h - 0.5f) * spacing * 0.6f;
            float t = tall * (0.65f + 0.5f * hash(float(i) * 7.9f + spacing));
            pine(c, x, base, t, t * 0.42f, k);
        }
    }

    // A ridge tent, lit from inside or dark.
    void tent(Canvas@ c, float x, float base, float s, const Color &in k, bool lit)
    {
        if (x + 140 * s < L || x - 140 * s > L + W) return;
        float w = 120 * s, h = 92 * s;
        // Guy ropes.
        c.line(x - w, base - h * 0.4f, x - w - 30 * s, base, 2, Color(0.3f, 0.3f, 0.35f));
        c.line(x + w, base - h * 0.4f, x + w + 30 * s, base, 2, Color(0.3f, 0.3f, 0.35f));
        tri(c, x - w - 4, base + 3, x + w + 4, base + 3, x, base - h - 6, Art::Ink);
        Color dim = lit ? k : tone(k, 0.45f);
        tri(c, x - w, base, x + w, base, x, base - h, dim);
        tri(c, x, base - h, x + w, base, x + w * 0.35f, base, tone(dim, 0.75f));
        // The door: a warm glow inside, or dark.
        Color inside = lit ? Color(1, 0.78f, 0.4f) : Color(0.05f, 0.04f, 0.06f);
        tri(c, x - w * 0.3f, base, x + w * 0.3f, base, x, base - h * 0.62f, inside);
        if (lit)
        {
            c.blend = BlendAdd;
            c.radial(x, base - h * 0.2f, w * 0.9f, h * 0.6f, Color(0.16f, 0.09f, 0.02f, 1), Color(0, 0, 0, 1));
            c.blend = BlendAlpha;
        }
        c.line(x, base - h, x, base - h - 14 * s, 3, Art::Ink);
        c.line(x - w * 0.6f, base - h * 0.4f, x, base - h + 4, 2, Color(1, 1, 1, lit ? 0.35f : 0.12f));
    }

    // Logs, flames that lick and flicker, sparks going up, and the light it throws.
    void campfire(Canvas@ c, float x, float base)
    {
        if (x + 300 < L || x - 300 > L + W) return;
        float flick = 0.85f + 0.15f * sin(Now * 13) * sin(Now * 7.3f);
        c.blend = BlendAdd;
        c.radial(x, base - 30, 300 * flick, 200 * flick, Color(0.4f, 0.22f, 0.06f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        // Stones round it, and the logs.
        for (int k = 0; k < 5; k++) c.ellipse(x - 44 + float(k) * 22, base + 2, 13, 8, Color(0.3f, 0.28f, 0.3f));
        c.push();
        c.translate(x, base - 8);
        c.rotate(-14);
        inkRound(c, -42, -7, 84, 14, 7, Color(0.45f, 0.28f, 0.14f), 2.5f);
        c.rotate(28);
        inkRound(c, -42, -7, 84, 14, 7, Color(0.5f, 0.32f, 0.16f), 2.5f);
        c.pop();
        // Flames: three tongues, each swaying.
        for (int k = 0; k < 3; k++)
        {
            float side = float(k - 1);
            float h = (62 - abs(side) * 18) * (0.85f + 0.2f * sin(Now * 9 + float(k) * 2));
            float lean = sin(Now * 5 + float(k)) * 7;
            float fx = x + side * 14;
            array<Vec2> outer = { Vec2(fx - 16, base - 12), Vec2(fx - 12, base - h * 0.5f), Vec2(fx + lean, base - h),
                                  Vec2(fx + 12, base - h * 0.45f), Vec2(fx + 16, base - 12) };
            c.polygon(outer, Color(1, 0.45f, 0.1f));
            array<Vec2> inner = { Vec2(fx - 8, base - 12), Vec2(fx - 5, base - h * 0.4f), Vec2(fx + lean * 0.7f, base - h * 0.7f),
                                  Vec2(fx + 6, base - h * 0.35f), Vec2(fx + 8, base - 12) };
            c.polygon(inner, Color(1, 0.85f, 0.3f));
        }
        // Sparks.
        c.blend = BlendAdd;
        for (int k = 0; k < 6; k++)
        {
            float t = fraction(Now * 0.6f + float(k) / 6);
            float sx = x + sin(Now * 2 + float(k) * 2.1f) * 20 * t + (hash(float(k)) - 0.5f) * 20;
            c.circle(sx, base - 40 - t * 140, 2.5f * (1 - t), Color(1, 0.6f, 0.2f, 1 - t));
        }
        c.blend = BlendAlpha;
    }

    float fraction(float x) { return x - floor(x); }

    // A wooden long-drop with a crescent moon cut in its door, lit from inside.
    void outhouse(Canvas@ c, float x, float base)
    {
        if (x + 70 < L || x - 70 > L + W) return;
        Color wood(0.42f, 0.28f, 0.17f), dark(0.3f, 0.19f, 0.11f);
        float w = 84, h = 150, x0 = x - w * 0.5f;
        c.rect(x0 - 3, base - h - 3, w + 6, h + 6, Art::Ink);
        c.rect(x0, base - h, w, h, wood);
        for (int k = 1; k < 5; k++) c.line(x0 + float(k) * w / 5, base - h, x0 + float(k) * w / 5, base, 2, dark);
        // The roof, sloping.
        quad(c, x0 - 14, base - h + 6, x0 + w + 14, base - h - 14, x0 + w + 14, base - h - 2, x0 - 14, base - h + 18, Art::Ink);
        quad(c, x0 - 11, base - h + 8, x0 + w + 11, base - h - 11, x0 + w + 11, base - h - 4, x0 - 11, base - h + 15, Color(0.3f, 0.3f, 0.34f));
        // The door, and its moon glowing.
        c.rect(x0 + 10, base - h + 14, w - 20, h - 14, dark);
        c.rect(x0 + 13, base - h + 17, w - 26, h - 17, Color(0.47f, 0.32f, 0.2f));
        c.line(x0 + 14, base - h + 60, x0 + w - 14, base - h + 80, 5, dark);
        float mx = x, my = base - h + 42;
        c.blend = BlendAdd;
        c.radial(mx, my, 34, 34, Color(0.35f, 0.25f, 0.05f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        c.circle(mx, my, 11, Color(1, 0.85f, 0.4f));
        c.circle(mx + 5, my - 3, 10, Color(0.47f, 0.32f, 0.2f));
        c.circle(x0 + w - 20, base - 70, 4, Art::Ink);
        // A loo roll on a nail outside.
        inkCircle(c, x0 - 14, base - 90, 9, Color(0.95f, 0.93f, 0.88f), 2.5f);
        c.circle(x0 - 14, base - 90, 3, Color(0.6f, 0.5f, 0.4f));
    }

    // ================================================================== 4: Down The Pipes

    // A sewer: slimy walls with brick showing, arched tunnel mouths going off into the dark, big riveted pipes, drips,
    // a rusty grate, rats, glowing slime, and a walkway over a channel of murky green water.
    void sewer(Canvas@ c)
    {
        // The wall, dimmer up toward the vault.
        Color wallTop(0.1f, 0.13f, 0.12f), wall(0.22f, 0.27f, 0.22f);
        if (T < G - 760) c.rect(L, T, W, G - 760 - T, wallTop);
        c.gradient(L, G - 760, W, 760, wallTop, wall);
        // Arches, every so far, and brick patches and grates between.
        int a = firstOf(760, 560, 300), b = lastOf(760, 560, 300);
        for (int k = a; k <= b && k < a + 10; k++) arch(c, 560 + float(k) * 760, G);
        for (int k = a; k <= b && k < a + 10; k++)
        {
            float ax = 560 + float(k) * 760;
            bricks(c, ax + 300, G - 330, k);
            bricks(c, ax - 20, G - 740, k + 7);
            grate(c, ax + 380, G - 120);
            slime(c, ax + 210, G - 520, float(k));
        }
        // The pipes: a big one high up, a rusty one under it, and drop pipes down to the walkway.
        for (int k = a; k <= b && k < a + 10; k++) dropPipe(c, 560 + float(k) * 760 + 380, G - 600, G - 250, float(k));
        pipe(c, G - 600, 34, Color(0.46f, 0.52f, 0.46f), 300, 0);
        pipe(c, G - 520, 16, Color(0.6f, 0.34f, 0.2f), 240, 120);
        // A rat running along the big pipe, and one sitting on the walkway.
        float run = Now * 70;
        float rx = L - 60 + (run - floor(run / (W + 120)) * (W + 120));
        rat(c, rx, G - 634, 1, Now * 18);
        rat(c, 300, G - 2, -1, 0);
        // The walkway: a concrete edge and a face of stone blocks, over the channel.
        float deep = max(400.0f, B - G + 20);
        float face = G + 70;
        c.gradient(L, face, W, deep, Color(0.2f, 0.33f, 0.12f), Color(0.05f, 0.1f, 0.04f));
        // The water's flow: streaks moving along.
        c.blend = BlendAdd;
        int fa = firstOf(90, 0, 60), fb = lastOf(90, 0, 60);
        for (int k = fa; k <= fb && k < fa + 60; k++)
        {
            float y = face + 16 + hash(float(k) * 2.7f) * 70;
            float x = float(k) * 90 + fraction(Now * 0.35f + hash(float(k))) * 90;
            float l = 16 + hash(float(k) * 4.1f) * 24;
            c.line(x, y, x + l, y, 2.5f, Color(0.12f, 0.2f, 0.06f, 1));
        }
        c.blend = BlendAlpha;
        // A bit of rubbish floating by.
        float bob = fraction(Now * 0.03f);
        float fx = L + bob * (W + 100) - 50;
        c.ellipse(fx, face + 30 + sin(Now * 2) * 2, 16, 5, Color(0.5f, 0.45f, 0.3f));
        c.rect(L, G, W, 70, Color(0.36f, 0.38f, 0.32f));
        for (float x = floor(L / 120) * 120; x < L + W; x += 120)
        {
            c.line(x, G + 14, x, G + 70, 3, Color(0.22f, 0.24f, 0.2f));
            c.line(x + 3, G + 14, x + 3, G + 70, 2, Color(1, 1, 1, 0.08f));
        }
        c.line(L, G + 42, L + W, G + 42, 3, Color(0.22f, 0.24f, 0.2f));
        c.gradient(L, G + 14, W, 20, Color(0, 0, 0, 0.3f), Color(0, 0, 0, 0));
        c.rect(L, G - 3, W, 20, Art::Ink);
        c.rect(L, G, W, 14, Color(0.58f, 0.6f, 0.52f));
        c.rect(L, G, W, 3, Color(0.75f, 0.77f, 0.68f));
        c.rect(L, G + 70, W, 4, Art::Ink);
        // Moss down the walkway's face.
        int ma = firstOf(170, 0, 40), mb = lastOf(170, 0, 40);
        for (int k = ma; k <= mb && k < ma + 40; k++)
        {
            float x = float(k) * 170 + hash(float(k) * 3.9f) * 100;
            float l = 14 + hash(float(k) * 6.6f) * 30;
            c.roundRect(x, G + 12, 26, l, 8, Color(0.3f, 0.45f, 0.16f));
            c.roundRect(x + 8, G + 12, 9, l + 12, 4, Color(0.3f, 0.45f, 0.16f));
        }
        // The drips, falling from the drop pipes and splashing on the walkway.
        for (int k = a; k <= b && k < a + 10; k++)
        {
            float px = 560 + float(k) * 760 + 380;
            float t = fraction(Now * 0.8f + float(k) * 0.37f);
            float y = G - 236 + t * t * 236;
            c.ellipse(px, y, 4, 6, Color(0.6f, 0.85f, 0.5f, 0.9f));
            float s2 = fraction(Now * 0.8f + float(k) * 0.37f + 0.5f);
            if (s2 < 0.25f) c.ellipseLine(px, G + 4, 8 + s2 * 80, 3 + s2 * 10, 2, Color(0.7f, 0.9f, 0.6f, 1 - s2 * 4));
        }
    }

    // A tunnel mouth: a ring of brick round a dark opening, smaller arches going off into it, and a far green glow.
    void arch(Canvas@ c, float x, float base)
    {
        if (x + 280 < L || x - 280 > L + W) return;
        float r = 200, spring = base - 260;
        // The brick ring and jambs, in one mortar colour first.
        Color mortar(0.12f, 0.12f, 0.1f), brick(0.46f, 0.29f, 0.2f), brick2(0.52f, 0.34f, 0.23f);
        c.rect(x - r - 46, spring, r * 2 + 92, base - spring, mortar);
        c.circle(x, spring, r + 46, mortar);
        // The opening.
        array<Vec2> hole;
        hole.insertLast(Vec2(x - r, base));
        for (int k = 0; k <= 12; k++)
        {
            float a = (180 + float(k) * 15) * 3.14159f / 180;
            hole.insertLast(Vec2(x + cos(a) * r, spring + sin(a) * r));
        }
        hole.insertLast(Vec2(x + r, base));
        // The voussoirs.
        for (int k = 0; k < 11; k++)
        {
            float a0 = (180 + float(k) * 180 / 11 + 0.8f) * 3.14159f / 180, a1 = (180 + float(k + 1) * 180 / 11 - 0.8f) * 3.14159f / 180;
            quad(c, x + cos(a0) * (r + 3), spring + sin(a0) * (r + 3), x + cos(a0) * (r + 42), spring + sin(a0) * (r + 42),
                 x + cos(a1) * (r + 42), spring + sin(a1) * (r + 42), x + cos(a1) * (r + 3), spring + sin(a1) * (r + 3), k % 2 == 0 ? brick : brick2);
        }
        // The jambs.
        for (int k = 0; k < 7; k++)
        {
            float y = spring + float(k) * 38;
            float w = k % 2 == 0 ? 40 : 30;
            c.rect(x - r - 43, y + 3, w, 34, k % 2 == 0 ? brick2 : brick);
            c.rect(x + r + 43 - w, y + 3, w, 34, k % 2 == 0 ? brick : brick2);
        }
        c.polygon(hole, Color(0.03f, 0.05f, 0.04f));
        // Going off into the dark: the ledges and water inside, and arches each smaller and dimmer.
        float vy = base - 150;
        quad(c, x - r, base, x + r, base, x + 18, vy, x - 18, vy, Color(0.1f, 0.13f, 0.1f));
        quad(c, x - r * 0.62f, base, x + r * 0.62f, base, x + 10, vy, x - 10, vy, Color(0.08f, 0.16f, 0.06f));
        for (int k = 0; k < 4; k++)
        {
            float s = 0.78f - float(k) * 0.18f;
            float bottom = base - 150 * (1 - s), sy = bottom - 260 * s;
            array<Vec2> ring;
            ring.insertLast(Vec2(x - r * s, bottom));
            for (int i = 0; i <= 10; i++)
            {
                float a = (180 + float(i) * 18) * 3.14159f / 180;
                ring.insertLast(Vec2(x + cos(a) * r * s, sy + sin(a) * r * s));
            }
            ring.insertLast(Vec2(x + r * s, bottom));
            float lit = 0.17f - float(k) * 0.03f;
            c.polyline(ring, 12 * s, Color(lit, lit * 1.25f, lit, 1));
        }
        c.blend = BlendAdd;
        c.radial(x, vy - 20, 60, 50, Color(0.12f, 0.25f, 0.06f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        // The top of the ring, lit.
        c.arc(x, spring, r + 42, 4, 200, 340, Color(1, 1, 1, 0.12f));
        // Slime dribbling over the keystone.
        float drip = 18 + sin(Now * 0.9f + x) * 8;
        c.roundRect(x - 14, spring - r - 44, 28, 40 + drip, 10, Color(0.45f, 0.75f, 0.2f));
        c.roundRect(x - 4, spring - r - 10, 9, drip + 18, 4, Color(0.45f, 0.75f, 0.2f));
        c.circle(x, spring - r + drip + 10, 6, Color(0.45f, 0.75f, 0.2f));
    }

    // Plaster fallen away, and brick showing through.
    void bricks(Canvas@ c, float x, float y, int seed)
    {
        if (x + 120 < L || x - 120 > L + W) return;
        float s = float(seed);
        c.ellipse(x - 4, y + 34, 100, 56, Color(0.16f, 0.19f, 0.16f));
        for (int row = 0; row < 3; row++)
        {
            int n = row == 1 ? 3 : 2;
            float ox = row == 1 ? -90.0f : -60.0f;
            for (int i = 0; i < n; i++)
            {
                float bx = x + ox + float(i) * 62 + (hash(s + float(row)) - 0.5f) * 10, by = y + float(row) * 30;
                c.roundRect(bx, by, 56, 24, 4, Color(0.13f, 0.12f, 0.1f));
                c.roundRect(bx + 2, by + 2, 52, 20, 3, hash(s + float(row * 3 + i)) > 0.5f ? Color(0.48f, 0.3f, 0.2f) : Color(0.42f, 0.26f, 0.18f));
                c.rect(bx + 5, by + 4, 30, 3, Color(1, 1, 1, 0.12f));
            }
        }
    }

    // A rusty grate in the wall, with a glow of something nasty behind it.
    void grate(Canvas@ c, float x, float y)
    {
        if (x + 80 < L || x - 80 > L + W) return;
        Color rust(0.55f, 0.3f, 0.16f), rustLight(0.75f, 0.45f, 0.24f);
        c.circle(x, y, 66, Art::Ink);
        c.circle(x, y, 62, rust);
        c.circle(x, y, 52, Color(0.03f, 0.05f, 0.03f));
        c.blend = BlendAdd;
        c.radial(x, y + 10, 46, 40, Color(0.1f, 0.22f, 0.04f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        for (int k = -2; k <= 2; k++)
        {
            float bx = x + float(k) * 19, half = sqrt(max(0.0f, 52 * 52 - (float(k) * 19) * (float(k) * 19)));
            c.line(bx, y - half, bx, y + half, 8, Art::Ink);
            c.line(bx, y - half, bx, y + half, 5, rust);
            c.line(bx - 1, y - half, bx - 1, y + half, 1.5f, rustLight);
        }
        c.arc(x, y, 58, 4, 200, 280, rustLight);
        // Rust running down from it.
        c.roundRect(x + 20, y + 58, 8, 40, 4, Color(0.45f, 0.24f, 0.12f, 0.7f));
        c.roundRect(x - 30, y + 56, 6, 28, 3, Color(0.45f, 0.24f, 0.12f, 0.7f));
    }

    // Glowing slime: a blob on the wall, a glow round it, and drips.
    void slime(Canvas@ c, float x, float y, float seed)
    {
        if (x + 120 < L || x - 120 > L + W) return;
        float pulse = 0.75f + 0.25f * sin(Now * 1.6f + seed);
        c.blend = BlendAdd;
        c.radial(x, y + 20, 120, 90, Color(0.12f * pulse, 0.3f * pulse, 0.03f * pulse, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        Color goo(0.5f, 0.85f, 0.18f), gooLight(0.75f, 1, 0.45f);
        c.ellipse(x, y, 46, 16, goo);
        c.circle(x - 24, y + 4, 14, goo);
        c.circle(x + 20, y + 6, 12, goo);
        for (int k = 0; k < 3; k++)
        {
            float dx = x - 26 + float(k) * 24, l = 20 + 20 * fraction(Now * 0.3f + float(k) * 0.4f + seed);
            c.roundRect(dx - 4, y, 8, l, 4, goo);
            c.circle(dx, y + l, 6, goo);
        }
        c.ellipse(x - 12, y - 6, 16, 4, gooLight);
    }

    // A pipe all along the wall at some height, with flanges and rivets.
    void pipe(Canvas@ c, float y, float r, const Color &in k, float every, float offset)
    {
        Color light = tone(k, 1.35f), dark = tone(k, 0.6f);
        c.rect(L, y - r - 3, W, r * 2 + 6, Art::Ink);
        c.gradient(L, y - r, W, r, light, k);
        c.gradient(L, y, W, r, k, dark);
        c.rect(L, y - r * 0.6f, W, r * 0.18f, Color(1, 1, 1, 0.25f));
        c.gradient(L, y + r + 3, W, 30, Color(0, 0, 0, 0.3f), Color(0, 0, 0, 0));
        int a = firstOf(every, offset, 40), b = lastOf(every, offset, 40);
        for (int i = a; i <= b && i < a + 30; i++)
        {
            float x = offset + float(i) * every;
            c.rect(x - 14, y - r - 9, 28, r * 2 + 18, Art::Ink);
            c.gradient(x - 11, y - r - 6, 22, r + 6, tone(light, 1.1f), k);
            c.gradient(x - 11, y, 22, r + 6, k, dark);
            for (int j = -1; j <= 1; j++) c.circle(x, y + float(j) * r * 0.65f, 3, Color(0.15f, 0.12f, 0.1f));
        }
    }

    // A pipe down from the big one, ending in a mouth that drips.
    void dropPipe(Canvas@ c, float x, float top, float bottom, float seed)
    {
        if (x + 40 < L || x - 40 > L + W) return;
        Color k(0.42f, 0.48f, 0.42f);
        c.rect(x - 21, top, 42, bottom - top, Art::Ink);
        c.gradientAcross(x - 18, top, 18, bottom - top, tone(k, 1.3f), k);
        c.gradientAcross(x, top, 18, bottom - top, k, tone(k, 0.6f));
        c.rect(x - 26, bottom - 14, 52, 20, Art::Ink);
        c.rect(x - 23, bottom - 11, 46, 14, tone(k, 1.1f));
        c.ellipse(x, bottom + 6, 22, 7, Art::Ink);
        c.ellipse(x, bottom + 5, 17, 4, Color(0.05f, 0.08f, 0.05f));
        c.roundRect(x - 23, bottom - 40, 46, 10, 4, Art::Ink);
        c.rect(x - 20, bottom - 38, 40, 6, tone(k, 1.2f));
        // Green ooze round the mouth.
        c.roundRect(x - 10, bottom + 2, 10, 18 + sin(Now + seed) * 5, 5, Color(0.5f, 0.82f, 0.2f));
    }

    // A rat in silhouette, with a pink eye; legs scurry when it runs.
    void rat(Canvas@ c, float x, float base, float facing, float run)
    {
        if (x + 60 < L || x - 60 > L + W) return;
        Color k(0.08f, 0.08f, 0.09f);
        c.push();
        c.translate(x, base);
        c.scale(facing, 1);
        array<Vec2> tail = { Vec2(-20, -8), Vec2(-36, -4), Vec2(-48, -10 + sin(Now * 3) * 4), Vec2(-58, -18) };
        c.polyline(tail, 3, k);
        float leg = run != 0 ? sin(run) * 4 : 0.0f;
        c.line(-10, -6, -12 + leg, 0, 4, k);
        c.line(10, -6, 12 - leg, 0, 4, k);
        c.ellipse(0, -14, 24, 12, k);
        c.ellipse(20, -18, 13, 9, k);
        tri(c, 26, -22, 26, -12, 40, -15, k);
        c.circle(14, -28, 6, k);
        c.circle(14, -28, 3, Color(0.5f, 0.3f, 0.35f));
        c.circle(25, -20, 2.2f, Color(1, 0.35f, 0.35f));
        c.line(36, -16, 46, -20, 1, Color(0.6f, 0.6f, 0.6f, 0.6f));
        c.line(36, -14, 46, -12, 1, Color(0.6f, 0.6f, 0.6f, 0.6f));
        c.pop();
    }

    // Over the play in the sewer: the shimmer of the water, below the walkway.
    void sewerFront(Canvas@ c)
    {
        c.blend = BlendAdd;
        int a = firstOf(150, 0, 40), b = lastOf(150, 0, 40);
        for (int k = a; k <= b && k < a + 30; k++)
        {
            float x = float(k) * 150 + hash(float(k) * 1.9f) * 100;
            float on = max(0.0f, sin(Now * 2.4f + float(k) * 1.7f));
            c.line(x, G + 78, x + 22, G + 78, 2, Color(0.25f * on, 0.35f * on, 0.15f * on, 1));
        }
        c.blend = BlendAlpha;
    }

    // ================================================================== 5: Number Two in Space

    // Inside a space station: panelled walls with vents and blinking lights, a big porthole on the Earth, little ones
    // on the stars, a zero-g toilet drifting about, hazard stripes and a walkway of metal plates.
    void station(Canvas@ c)
    {
        Color wall(0.22f, 0.26f, 0.36f), seam(0.12f, 0.14f, 0.21f), face(0.3f, 0.35f, 0.47f), rim(0.4f, 0.46f, 0.6f);
        c.gradient(L, T, W, G - T, Color(0.16f, 0.19f, 0.27f), wall);
        // The panels.
        float pw = 260, ph = 190;
        int a = firstOf(pw, 0, 20), b = lastOf(pw, 0, 20);
        for (int j = 0; j < 8; j++)
        {
            float y1 = G - 64 - float(j) * ph;
            if (y1 < T) break;
            for (int i = a; i <= b && i < a + 30; i++)
            {
                float x = float(i) * pw;
                c.roundRect(x + 5, y1 - ph + 5, pw - 10, ph - 10, 10, seam);
                c.roundRect(x + 9, y1 - ph + 9, pw - 18, ph - 18, 8, face);
                c.rect(x + 18, y1 - ph + 11, pw - 36, 3, rim);
                float h = hash(float(i) * 3.3f + float(j) * 17.1f);
                if (h < 0.3f)
                {
                    // A vent.
                    for (int v = 0; v < 5; v++) c.roundRect(x + 70, y1 - ph + 50 + float(v) * 16, pw - 140, 7, 3, seam);
                }
                else if (h < 0.55f)
                {
                    // Blinking lights.
                    c.roundRect(x + pw - 74, y1 - 50, 54, 26, 6, seam);
                    c.blend = BlendAdd;
                    for (int l = 0; l < 3; l++)
                    {
                        float on = sin(Now * (1.5f + float(l)) + h * 40 + float(l) * 2) > 0 ? 1.0f : 0.25f;
                        Color lamp = l == 0 ? Color(0.9f, 0.2f, 0.15f) : l == 1 ? Color(0.2f, 0.9f, 0.3f) : Color(0.95f, 0.75f, 0.15f);
                        c.circle(x + pw - 62 + float(l) * 15, y1 - 37, 5, tone(lamp, on));
                        if (on > 0.5f) c.radial(x + pw - 62 + float(l) * 15, y1 - 37, 12, 12, tone(lamp, 0.35f), Color(0, 0, 0, 1));
                    }
                    c.blend = BlendAlpha;
                }
                if (h > 0.4f)
                {
                    for (int r = 0; r < 4; r++)
                        c.circle(x + (r % 2 == 0 ? 20.0f : pw - 20), y1 - ph + (r < 2 ? 20.0f : ph - 20), 3.5f, rim);
                }
            }
        }
        // The light strip along the top.
        float lt = G - 690;
        c.rect(L, lt - 14, W, 28, seam);
        c.rect(L, lt - 8, W, 16, Color(0.75f, 0.85f, 0.95f));
        c.blend = BlendAdd;
        c.gradient(L, lt + 8, W, 90, Color(0.12f, 0.15f, 0.2f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        // Portholes.
        int pa = firstOf(560, 820, 260), pb = lastOf(560, 820, 260);
        for (int k = pa; k <= pb && k < pa + 10; k++)
        {
            float x = 820 + float(k) * 560;
            if (k == 0) earthWindow(c, x, G - 440, 170);
            else if (k % 2 != 0) starWindow(c, x, G - 470, 62, float(k));
        }
        zeroG(c, 1140, G - 610);
        // Hazard stripes along the bottom of the wall.
        float hy = G - 58;
        c.rect(L, hy - 4, W, 42, Art::Ink);
        c.rect(L, hy, W, 34, Color(0.1f, 0.1f, 0.12f));
        int sa = firstOf(48, 0, 40), sb = lastOf(48, 0, 40);
        for (int k = sa; k <= sb && k < sa + 120; k++)
        {
            float x = float(k) * 48;
            quad(c, x, hy + 34, x + 24, hy + 34, x + 46, hy, x + 22, hy, Color(0.86f, 0.66f, 0.16f));
        }
        c.rect(L, hy, W, 4, Color(1, 1, 1, 0.15f));
        // The walkway: metal plates, seams and rivets, a tread, and a glowing strip under it.
        float deep = max(400.0f, B - G + 20);
        c.gradient(L, G, W, deep, Color(0.1f, 0.12f, 0.18f), Color(0.04f, 0.05f, 0.08f));
        c.rect(L, G - 3, W, 52, Art::Ink);
        c.gradient(L, G, W, 44, Color(0.6f, 0.65f, 0.74f), Color(0.42f, 0.46f, 0.56f));
        c.rect(L, G, W, 4, Color(0.85f, 0.9f, 0.96f));
        int fa = firstOf(160, 0, 20), fb = lastOf(160, 0, 20);
        for (int k = fa; k <= fb && k < fa + 60; k++)
        {
            float x = float(k) * 160;
            c.line(x, G + 2, x, G + 44, 3, Color(0.25f, 0.28f, 0.36f));
            c.circle(x + 12, G + 22, 3, Color(0.3f, 0.33f, 0.4f));
            c.circle(x + 148, G + 22, 3, Color(0.3f, 0.33f, 0.4f));
            for (int t = 0; t < 4; t++)
            {
                float tx = x + 34 + float(t) * 26;
                c.line(tx, G + 14 + float(t % 2) * 12, tx + 10, G + 10 + float(t % 2) * 12, 3, Color(0.72f, 0.77f, 0.85f));
            }
        }
        c.blend = BlendAdd;
        float glow = 0.75f + 0.25f * sin(Now * 2);
        c.rect(L, G + 56, W, 4, Color(0.15f * glow, 0.5f * glow, 0.8f * glow, 1));
        c.gradient(L, G + 60, W, 40, Color(0.05f, 0.15f, 0.25f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
    }

    // A round, bolted window frame; what is inside it is drawn between.
    void porthole(Canvas@ c, float x, float y, float r, bool behind)
    {
        if (behind)
        {
            c.circle(x + 6, y + 10, r + 32, Color(0, 0, 0, 0.25f));
            c.circle(x, y, r + 32, Art::Ink);
            c.circle(x, y, r + 28, Color(0.62f, 0.67f, 0.76f));
            c.circle(x, y, r + 12, Color(0.38f, 0.42f, 0.52f));
            c.circle(x, y, r + 4, Art::Ink);
            c.circle(x, y, r, Color(0.01f, 0.02f, 0.07f));
            return;
        }
        // The glass's shine, and the bolts.
        c.arc(x, y, r * 0.82f, r * 0.08f, 200, 250, Color(1, 1, 1, 0.22f));
        c.arc(x, y, r * 0.68f, r * 0.04f, 205, 235, Color(1, 1, 1, 0.16f));
        c.arc(x, y, r + 26, 4, 190, 280, Color(1, 1, 1, 0.35f));
        int bolts = r > 100 ? 12 : 8;
        for (int k = 0; k < bolts; k++)
        {
            float a = float(k) * 6.28318f / float(bolts);
            float bx = x + cos(a) * (r + 20), by = y + sin(a) * (r + 20);
            c.circle(bx, by, r > 100 ? 5.0f : 3.5f, Color(0.25f, 0.28f, 0.35f));
            c.circle(bx - 1, by - 1, r > 100 ? 2.5f : 1.5f, Color(0.85f, 0.88f, 0.95f));
        }
    }

    void stars(float x, float y, float r, int count, float seed, Canvas@ c)
    {
        for (int k = 0; k < count; k++)
        {
            float a = hash(seed + float(k) * 1.7f) * 6.28318f, d = sqrt(hash(seed + float(k) * 5.3f)) * r * 0.94f;
            float tw = 0.5f + 0.5f * sin(Now * (1 + hash(float(k) + seed) * 3) + float(k));
            c.circle(x + cos(a) * d, y + sin(a) * d, 1 + hash(seed + float(k) * 9.1f) * 1.5f, Color(0.9f, 0.92f, 1, 0.3f + 0.7f * tw));
        }
    }

    // The big window: the stars, and the Earth turning slowly.
    void earthWindow(Canvas@ c, float x, float y, float r)
    {
        if (x + r + 40 < L || x - r - 40 > L + W) return;
        porthole(c, x, y, r, true);
        stars(x, y, r, 36, 3.0f, c);
        // The Earth: shifted a little as the camera goes, as if far behind the glass.
        float shift = clamp((Cx - x) * 0.08f, -30, 30);
        Vec2 e(x + 26 + shift, y + 36);
        Vec2 d = inside(e, Vec2(x, y), r - 118);
        float er = 112;
        c.blend = BlendAdd;
        c.radial(d.x, d.y, er + 26, er + 26, Color(0.15f, 0.3f, 0.55f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        c.circle(d.x, d.y, er, Color(0.2f, 0.48f, 0.88f));
        c.circle(d.x - er * 0.15f, d.y - er * 0.15f, er * 0.8f, Color(0.25f, 0.56f, 0.94f));
        // Land, drifting round, kept inside the edge.
        for (int k = 0; k < 4; k++)
        {
            float u = fraction(Now * 0.012f + float(k) * 0.27f) * 3.2f - 1.6f;
            float lx = d.x + u * er, ly = d.y + (hash(float(k) * 2.2f) - 0.5f) * er * 1.2f;
            if (abs(u) > 1.3f) continue;
            float s = er * (0.22f + hash(float(k) * 4.4f) * 0.18f);
            array<Vec2> land;
            for (int p = 0; p < 9; p++)
            {
                float a = float(p) * 6.28318f / 9;
                float rr = s * (0.7f + 0.45f * hash(float(k) * 11 + float(p)));
                land.insertLast(inside(Vec2(lx + cos(a) * rr * 1.3f, ly + sin(a) * rr), d, er - 2));
            }
            c.polygon(land, k % 2 == 0 ? Color(0.35f, 0.72f, 0.35f) : Color(0.55f, 0.75f, 0.35f));
        }
        // Clouds over it.
        for (int k = 0; k < 3; k++)
        {
            float u = fraction(Now * 0.018f + float(k) * 0.37f) * 2.4f - 1.2f;
            Vec2 at = inside(Vec2(d.x + u * er, d.y + (float(k) - 1) * er * 0.5f), d, er - 16);
            c.ellipse(at.x, at.y, 26, 6, Color(1, 1, 1, 0.75f));
        }
        // The night side.
        array<Vec2> night;
        for (int k = 0; k <= 12; k++)
        {
            float a = (-80 + float(k) * 160 / 12) * 3.14159f / 180;
            night.insertLast(Vec2(d.x + cos(a + 0.5f) * er, d.y + sin(a + 0.5f) * er));
        }
        for (int k = 12; k >= 0; k--)
        {
            float a = (-80 + float(k) * 160 / 12) * 3.14159f / 180;
            Vec2 p(cos(a) * er * 0.35f, sin(a) * er);
            night.insertLast(Vec2(d.x + p.x * cos(0.5f) - p.y * sin(0.5f), d.y + p.x * sin(0.5f) + p.y * cos(0.5f)));
        }
        c.polygon(night, Color(0.02f, 0.03f, 0.12f, 0.6f));
        c.arc(d.x, d.y, er - 4, 5, 190, 260, Color(0.7f, 0.9f, 1, 0.6f));
        // A satellite going over.
        float st = fraction(Now * 0.05f);
        float sx = x - r + st * r * 2, sy = y - r * 0.55f + st * 30;
        if (Vec2(sx, sy).distance(Vec2(x, y)) < r - 10)
        {
            c.rect(sx - 4, sy - 3, 8, 6, Color(0.85f, 0.85f, 0.9f));
            c.rect(sx - 16, sy - 2, 10, 4, Color(0.3f, 0.5f, 0.9f));
            c.rect(sx + 6, sy - 2, 10, 4, Color(0.3f, 0.5f, 0.9f));
        }
        porthole(c, x, y, r, false);
    }

    void starWindow(Canvas@ c, float x, float y, float r, float seed)
    {
        if (x + r + 40 < L || x - r - 40 > L + W) return;
        porthole(c, x, y, r, true);
        stars(x, y, r, 12, seed * 7, c);
        if (int(seed) % 4 == 1)
        {
            // The moon, in this one.
            c.circle(x + r * 0.3f, y - r * 0.2f, r * 0.28f, Color(0.85f, 0.85f, 0.8f));
            c.circle(x + r * 0.36f, y - r * 0.15f, r * 0.07f, Color(0.7f, 0.7f, 0.68f));
        }
        porthole(c, x, y, r, false);
    }

    // The zero-g toilet, drifting and turning, its hose waving, a roll of paper unspooling after it.
    void zeroG(Canvas@ c, float x, float y)
    {
        float bob = sin(Now * 0.7f) * 16, turn = sin(Now * 0.45f) * 12;
        if (x + 160 < L || x - 160 > L + W) return;
        Color white(0.93f, 0.94f, 0.96f), shade(0.74f, 0.78f, 0.85f), edge(0.25f, 0.28f, 0.36f);
        c.push();
        c.translate(x, y + bob);
        c.rotate(turn);
        c.scale(0.8f, 0.8f);
        // The hose, waving.
        array<Vec2> hose;
        for (int k = 0; k <= 8; k++)
        {
            float u = float(k) / 8;
            hose.insertLast(Vec2(-60 - u * 120, 20 + sin(Now * 1.5f + u * 4) * 20 * u + u * 40));
        }
        c.polyline(hose, 16, edge);
        c.polyline(hose, 11, Color(0.95f, 0.6f, 0.15f));
        c.circle(-180, 60 + sin(Now * 1.5f + 4) * 20, 14, edge);
        c.circle(-180, 60 + sin(Now * 1.5f + 4) * 20, 10, Color(0.6f, 0.62f, 0.68f));
        // The tank and bowl.
        c.roundRect(-64, -110, 56, 100, 10, edge);
        c.roundRect(-60, -106, 48, 92, 8, white);
        c.rect(-26, -102, 12, 84, shade);
        array<Vec2> bowl = { Vec2(-60, -20), Vec2(80, -20), Vec2(76, 6), Vec2(56, 32), Vec2(30, 44), Vec2(34, 80), Vec2(-26, 80), Vec2(-20, 44), Vec2(-50, 20) };
        c.polygonLine(bowl, 6, edge);
        c.polygon(bowl, white);
        quad(c, 30, 44, 56, 32, 34, 80, 20, 80, shade);
        // The seat, with its straps and their buckles.
        c.roundRect(-64, -32, 150, 16, 8, edge);
        c.roundRect(-60, -29, 142, 10, 5, Color(0.98f, 0.98f, 1));
        c.line(-10, -40, 30, 8, 8, edge);
        c.line(-10, -40, 30, 8, 5, Color(1, 0.8f, 0.15f));
        c.line(40, -40, 10, 8, 8, edge);
        c.line(40, -40, 10, 8, 5, Color(1, 0.8f, 0.15f));
        c.rect(14, -20, 12, 10, Color(0.75f, 0.77f, 0.82f));
        // A warning light on the tank, blinking.
        float on = fraction(Now * 0.8f) < 0.5f ? 1.0f : 0.2f;
        c.circle(-36, -84, 8, edge);
        c.circle(-36, -84, 6, Color(0.95f * on, 0.2f * on, 0.15f * on));
        c.line(-50, -96, -50, -24, 3, Color(1, 1, 1, 0.7f));
        c.pop();
        // A loo roll tumbling along after it, its tail of paper.
        float rx = x + 130 + sin(Now * 0.6f) * 20, ry = y - 40 + bob * 0.6f + cos(Now * 0.5f) * 14;
        array<Vec2> tail;
        for (int k = 0; k <= 8; k++)
        {
            float u = float(k) / 8;
            tail.insertLast(Vec2(rx + u * 120, ry + 6 + sin(Now * 1.2f + u * 5) * 16 * u));
        }
        c.polyline(tail, 11, edge);
        c.polyline(tail, 7, Color(0.97f, 0.96f, 0.92f));
        c.push();
        c.translate(rx, ry);
        c.rotate(Now * 30);
        c.roundRect(-14, -16, 28, 32, 6, edge);
        c.roundRect(-11, -13, 22, 26, 4, Color(0.97f, 0.96f, 0.92f));
        c.ellipse(0, -13, 11, 4, Color(0.7f, 0.6f, 0.45f));
        c.pop();
    }

    // ================================================================== 6: The Royal Flush

    // Lord Flushington's palace: cream walls with gold damask over a royal blue dado, marble columns with gilt tops,
    // red velvet swags with gold tassels, a chandelier, gilt frames (one of a crowned golden toilet), and a polished
    // checked marble floor that shows the columns in it.
    void palace(Canvas@ c)
    {
        float dado = G - 260, cornice = G - 650;
        // The upper wall, and its damask.
        c.gradient(L, T, W, dado - T, Color(0.97f, 0.9f, 0.74f), Color(0.93f, 0.83f, 0.64f));
        int a = firstOf(100, 0, 20), b = lastOf(100, 0, 20);
        for (float y = dado - 50; y > T - 50; y -= 100)
        {
            bool odd = int(floor(y / 100)) % 2 != 0;
            for (int k = a; k <= b && k < a + 60; k++)
            {
                float x = float(k) * 100 + (odd ? 50.0f : 0.0f);
                quad(c, x, y - 18, x + 11, y, x, y + 18, x - 11, y, Color(0.85f, 0.7f, 0.42f, 0.4f));
                c.circle(x, y - 24, 3.5f, Color(0.85f, 0.7f, 0.42f, 0.4f));
            }
        }
        // The dado: royal blue, panelled in gold.
        c.gradient(L, dado, W, G - dado, Color(0.2f, 0.27f, 0.56f), Color(0.13f, 0.18f, 0.42f));
        int pa = firstOf(160, 0, 20), pb = lastOf(160, 0, 20);
        for (int k = pa; k <= pb && k < pa + 40; k++)
        {
            float x = float(k) * 160;
            c.rectLine(x + 18, dado + 40, 124, G - dado - 80, 5, Color(0.08f, 0.1f, 0.25f, 0.6f));
            c.rectLine(x + 16, dado + 38, 124, G - dado - 80, 3, Art::GoldDark);
            c.rect(x + 16, dado + 38, 124, 2, Art::GoldLight);
        }
        // The dado rail.
        c.rect(L, dado - 12, W, 22, Art::Ink);
        c.rect(L, dado - 9, W, 16, Art::Gold);
        c.rect(L, dado - 9, W, 5, Art::GoldLight);
        c.rect(L, dado + 3, W, 4, Art::GoldDark);
        c.gradient(L, dado + 10, W, 14, Color(0, 0, 0, 0.25f), Color(0, 0, 0, 0));
        // Bays between columns: a painting, the portrait, or a chandelier.
        int ca = firstOf(640, -180, 400), cb = lastOf(640, -180, 400);
        for (int k = ca; k <= cb && k < ca + 10; k++)
        {
            float x = -180 + float(k) * 640 + 320;
            int bay = ((k % 3) + 3) % 3;
            if (bay == 0) painting(c, x, G - 500);
            else if (bay == 1) portrait(c, x, G - 530);
        }
        // The cornice along the top.
        c.rect(L, cornice - 4, W, 44, Art::Ink);
        c.gradient(L, cornice, W, 36, Art::GoldLight, Art::GoldDark);
        c.rect(L, cornice + 14, W, 5, Art::GoldDark);
        int da = firstOf(40, 0, 20), db = lastOf(40, 0, 20);
        for (int k = da; k <= db && k < da + 120; k++) c.rect(float(k) * 40 + 8, cornice + 22, 22, 12, Color(0.62f, 0.4f, 0.04f, 0.6f));
        if (T < cornice) c.gradient(L, T, W, min(cornice - T, 140.0f), Color(0.5f, 0.35f, 0.2f, 0.25f), Color(0.5f, 0.35f, 0.2f, 0));
        // The columns.
        for (int k = ca; k <= cb + 1 && k < ca + 11; k++) column(c, -180 + float(k) * 640, cornice + 40, G);
        // Swags of velvet between them, and tassels.
        for (int k = ca; k <= cb && k < ca + 10; k++)
        {
            float x0 = -180 + float(k) * 640 + 60, x1 = x0 + 520;
            swag(c, x0, x0 + 260, cornice + 40, 64);
            swag(c, x0 + 260, x1, cornice + 40, 64);
        }
        for (int k = ca; k <= cb + 1 && k < ca + 11; k++)
        {
            float x = -180 + float(k) * 640;
            drape(c, x - 60, cornice + 40, -1);
            drape(c, x + 60, cornice + 40, 1);
            tassel(c, x - 66, cornice + 150, float(k) + 0.5f);
            tassel(c, x + 66, cornice + 150, float(k) + 0.7f);
        }
        for (int k = ca; k <= cb && k < ca + 10; k++)
        {
            int bay = ((k % 3) + 3) % 3;
            if (bay == 2) chandelier(c, -180 + float(k) * 640 + 320, G - 540, cornice + 40);
        }
        // The skirting, gold.
        c.rect(L, G - 22, W, 24, Art::Ink);
        c.rect(L, G - 19, W, 19, Art::Gold);
        c.rect(L, G - 19, W, 5, Art::GoldLight);
        c.rect(L, G - 6, W, 4, Art::GoldDark);
        // The floor: checked marble, polished, the columns showing in it.
        float deep = max(400.0f, B - G + 20);
        c.rect(L, G, W, deep, Color(0.12f, 0.1f, 0.12f));
        float sq = 80;
        for (int row = 0; row < 4; row++)
        {
            float y0 = G + float(row) * 32;
            for (float x = floor(L / sq) * sq; x < L + W; x += sq)
            {
                bool white = (int(floor(x / sq)) + row) % 2 == 0;
                c.rect(x, y0, sq, 32, white ? Color(0.95f, 0.93f, 0.88f) : Color(0.16f, 0.14f, 0.18f));
                // A vein through the white ones.
                if (white && hash(floor(x / sq) * 3.1f + float(row)) > 0.5f)
                    c.line(x + 10, y0 + 6 + hash(x) * 10, x + sq - 16, y0 + 18 + hash(x + 1) * 10, 1.5f, Color(0.7f, 0.66f, 0.62f, 0.6f));
            }
        }
        // Reflections: the columns and the skirting, upside down and fading.
        c.gradient(L, G, W, 20, Color(1, 0.8f, 0.2f, 0.35f), Color(1, 0.8f, 0.2f, 0));
        for (int k = ca; k <= cb + 1 && k < ca + 11; k++)
        {
            float x = -180 + float(k) * 640;
            c.gradient(x - 48, G, 96, 110, Color(1, 0.97f, 0.9f, 0.35f), Color(1, 0.97f, 0.9f, 0));
            c.gradient(x - 64, G, 128, 26, Color(1, 0.8f, 0.2f, 0.35f), Color(1, 0.8f, 0.2f, 0));
        }
        c.gradient(L, G + 40, W, 90, Color(0, 0, 0, 0), Color(0.05f, 0.03f, 0.05f, 0.5f));
        c.gradient(L, G + 130, W, max(0.0f, deep - 130), Color(0.05f, 0.03f, 0.05f, 0.5f), Color(0.03f, 0.02f, 0.03f, 0.9f));
        // A gleam sliding slowly along the polish.
        float gx = L + fraction(Now * 0.06f) * (W + 400) - 200;
        c.blend = BlendAdd;
        quad(c, gx, G + 2, gx + 60, G + 2, gx + 20, G + 120, gx - 40, G + 120, Color(0.12f, 0.11f, 0.09f, 1));
        c.blend = BlendAlpha;
    }

    // A marble column: a gold base, a fluted shaft, a gold capital with scrolls.
    void column(Canvas@ c, float x, float top, float base)
    {
        if (x + 90 < L || x - 90 > L + W) return;
        float w = 84;
        // The shaft, lit from the left.
        c.rect(x - w * 0.5f - 3, top, w + 6, base - top, Art::Ink);
        c.gradientAcross(x - w * 0.5f, top, w * 0.45f, base - top, Color(0.88f, 0.85f, 0.8f), Color(1, 0.99f, 0.96f));
        c.gradientAcross(x - w * 0.05f, top, w * 0.55f, base - top, Color(1, 0.99f, 0.96f), Color(0.72f, 0.68f, 0.66f));
        for (int k = -2; k <= 2; k++)
        {
            if (k == 0) continue;
            c.line(x + float(k) * 15, top + 40, x + float(k) * 15, base - 60, 3, Color(0.6f, 0.56f, 0.55f, 0.45f));
        }
        c.line(x - 8, top + 40, x - 8, base - 60, 4, Color(1, 1, 1, 0.7f));
        // The capital: a block, and a scroll each side.
        inkRect(c, x - 58, top, 116, 18, Art::Gold);
        c.rect(x - 58, top, 116, 5, Art::GoldLight);
        for (int s = -1; s <= 1; s += 2)
        {
            float vx = x + float(s) * 52;
            inkCircle(c, vx, top + 26, 14, Art::Gold);
            c.ring(vx, top + 26, 7, 3, Art::GoldDark);
            c.circle(vx, top + 26, 3, Art::GoldDark);
        }
        inkRect(c, x - 44, top + 18, 88, 22, Art::Gold);
        c.rect(x - 44, top + 32, 88, 4, Art::GoldDark);
        // The base: a torus and a plinth.
        inkRound(c, x - 54, base - 58, 108, 18, 9, Art::Gold);
        c.rect(x - 50, base - 55, 100, 4, Art::GoldLight);
        inkRect(c, x - 62, base - 40, 124, 40, Art::Gold);
        c.rect(x - 62, base - 40, 124, 6, Art::GoldLight);
        c.rect(x - 62, base - 10, 124, 10, Art::GoldDark);
    }

    // A velvet swag: hung from two points on the cornice, dipping, with folds and a gold fringe along its edge.
    void swag(Canvas@ c, float x0, float x1, float y, float dip)
    {
        if (x1 < L - 20 || x0 > L + W + 20) return;
        Color velvet(0.72f, 0.08f, 0.14f), deepRed(0.45f, 0.03f, 0.08f), light(0.9f, 0.3f, 0.32f);
        array<Vec2> p;
        array<Vec2> edge;
        for (int k = 0; k <= 12; k++)
        {
            float u = float(k) / 12;
            p.insertLast(Vec2(x0 + (x1 - x0) * u, y - 2));
        }
        for (int k = 12; k >= 0; k--)
        {
            float u = float(k) / 12;
            Vec2 q(x0 + (x1 - x0) * u, y + sin(u * 3.14159f) * dip + 6);
            p.insertLast(q);
            edge.insertLast(q);
        }
        c.polygonLine(p, 5, Art::Ink);
        c.polygon(p, velvet);
        // Folds: curves following the dip, darker and lighter.
        for (int f = 1; f <= 3; f++)
        {
            array<Vec2> fold;
            float d = dip * float(f) / 4;
            for (int k = 1; k < 12; k++)
            {
                float u = float(k) / 12;
                fold.insertLast(Vec2(x0 + (x1 - x0) * u, y + sin(u * 3.14159f) * d + 2));
            }
            c.polyline(fold, 5, deepRed);
            if (f < 3)
            {
                for (uint i = 0; i < fold.length(); i++) fold[i] = fold[i] + Vec2(0, -5);
                c.polyline(fold, 2, light);
            }
        }
        c.polyline(edge, 9, Art::GoldDark);
        c.polyline(edge, 5, Art::Gold);
    }

    // A tail of curtain hanging beside a column.
    void drape(Canvas@ c, float x, float y, float side)
    {
        if (x + 80 < L || x - 80 > L + W) return;
        Color velvet(0.72f, 0.08f, 0.14f), deepRed(0.45f, 0.03f, 0.08f);
        float sway = sin(Now * 0.8f + x * 0.01f) * 3;
        array<Vec2> p = { Vec2(x - side * 10, y - 2), Vec2(x + side * 60, y - 2), Vec2(x + side * 34 + sway, y + 80),
                          Vec2(x + side * 14 + sway, y + 110), Vec2(x - side * 4 + sway, y + 104) };
        c.polygonLine(p, 5, Art::Ink);
        c.polygon(p, velvet);
        c.line(x + side * 16, y + 4, x + side * 12 + sway, y + 100, 5, deepRed);
        c.line(x + side * 38, y + 4, x + side * 26 + sway, y + 84, 4, deepRed);
        c.line(x + side * 34 + sway, y + 80, x + side * 14 + sway, y + 110, 5, Art::Gold);
    }

    // A gold tassel on a cord, swinging a little.
    void tassel(Canvas@ c, float x, float y, float seed)
    {
        if (x + 30 < L || x - 30 > L + W) return;
        float swing = sin(Now * 1.4f + seed * 2) * 4;
        float tx = x + swing, ty = y + 30;
        c.line(x, y - 20, tx, ty, 3, Art::GoldDark);
        inkCircle(c, tx, ty, 8, Art::Gold, 2.5f);
        array<Vec2> skirt = { Vec2(tx - 7, ty + 6), Vec2(tx + 7, ty + 6), Vec2(tx + 13, ty + 40), Vec2(tx - 13, ty + 40) };
        c.polygonLine(skirt, 4, Art::Ink);
        c.polygon(skirt, Art::Gold);
        for (int k = -2; k <= 2; k++) c.line(tx + float(k) * 4, ty + 12, tx + float(k) * 5.5f, ty + 38, 1.5f, Art::GoldDark);
        c.circle(tx - 3, ty - 3, 2.5f, Art::GoldLight);
    }

    // A gilt frame, with a bevel, a light edge and a knob at each corner.
    void frame(Canvas@ c, float x, float y, float w, float h)
    {
        c.rect(x + 8, y + 12, w, h, Color(0.2f, 0.1f, 0, 0.25f));
        c.rect(x - 4, y - 4, w + 8, h + 8, Art::Ink);
        c.rect(x, y, w, h, Art::GoldDark);
        c.rect(x + 4, y + 4, w - 8, h - 8, Art::Gold);
        c.rect(x + 4, y + 4, w - 8, 5, Art::GoldLight);
        c.rect(x + 4, y + 4, 5, h - 8, Art::GoldLight);
        c.rect(x + 18, y + 18, w - 36, h - 36, Art::GoldDark);
        c.rect(x + 20, y + 20, w - 40, h - 40, Art::Ink);
        for (int k = 0; k < 4; k++)
        {
            float cx = k % 2 == 0 ? x : x + w, cy = k < 2 ? y : y + h;
            inkCircle(c, cx, cy, 10, Art::Gold, 2.5f);
            c.circle(cx - 3, cy - 3, 3, Art::GoldLight);
        }
    }

    // A landscape in oils: a hill, a tree and, on the hill, a little privy.
    void painting(Canvas@ c, float x, float y)
    {
        float w = 250, h = 180, x0 = x - w * 0.5f;
        if (x0 + w + 20 < L || x0 - 20 > L + W) return;
        frame(c, x0, y, w, h);
        float ix = x0 + 22, iy = y + 22, iw = w - 44, ih = h - 44;
        c.gradient(ix, iy, iw, ih * 0.7f, Color(0.5f, 0.7f, 0.85f), Color(0.95f, 0.88f, 0.7f));
        c.gradient(ix, iy + ih * 0.7f, iw, ih * 0.3f, Color(0.45f, 0.6f, 0.3f), Color(0.3f, 0.45f, 0.22f));
        c.circle(ix + iw * 0.78f, iy + ih * 0.28f, 14, Color(1, 0.92f, 0.6f));
        c.ellipse(ix + iw * 0.4f, iy + ih * 0.78f, iw * 0.45f, ih * 0.25f, Color(0.5f, 0.66f, 0.32f));
        // The tree.
        c.rect(ix + iw * 0.15f - 3, iy + ih * 0.45f, 6, ih * 0.3f, Color(0.4f, 0.26f, 0.15f));
        c.circle(ix + iw * 0.15f, iy + ih * 0.42f, 18, Color(0.3f, 0.5f, 0.25f));
        // The privy, with its little moon.
        float px = ix + iw * 0.45f, py = iy + ih * 0.56f;
        c.rect(px - 9, py, 18, 22, Color(0.5f, 0.33f, 0.2f));
        tri(c, px - 12, py + 1, px + 12, py + 1, px, py - 9, Color(0.35f, 0.22f, 0.15f));
        c.circle(px, py + 7, 2.5f, Color(1, 0.9f, 0.5f));
        c.rect(ix, iy, iw, ih, Color(1, 0.9f, 0.6f, 0.08f));
    }

    // His Flushness, the golden throne himself, in a crown.
    void portrait(Canvas@ c, float x, float y)
    {
        float w = 210, h = 262, x0 = x - w * 0.5f;
        if (x0 + w + 20 < L || x0 - 20 > L + W) return;
        frame(c, x0, y, w, h);
        float ix = x0 + 22, iy = y + 22, iw = w - 44, ih = h - 44;
        c.gradient(ix, iy, iw, ih, Color(0.2f, 0.32f, 0.3f), Color(0.08f, 0.14f, 0.13f));
        c.radial(ix + iw * 0.5f, iy + ih * 0.45f, iw * 0.55f, ih * 0.45f, Color(0.4f, 0.5f, 0.42f, 0.6f), Color(0.4f, 0.5f, 0.42f, 0));
        // A red cushion for it to sit on.
        c.roundRect(ix + 10, iy + ih - 40, iw - 20, 30, 12, Color(0.6f, 0.06f, 0.12f));
        c.roundRect(ix + 16, iy + ih - 38, iw - 32, 8, 4, Color(0.85f, 0.25f, 0.3f));
        // The toilet, facing us: tank, lid up, bowl, foot.
        c.push();
        c.translate(ix + iw * 0.5f, iy + ih - 34);
        c.scale(0.78f, 0.78f);
        float tx = 0, ty = 0;
        inkRound(c, tx - 36, ty - 168, 72, 54, 8, Art::Gold, 2.5f);
        c.rect(tx - 32, ty - 162, 10, 44, Art::GoldLight);
        inkRound(c, tx - 30, ty - 124, 60, 54, 20, Art::GoldDark, 2.5f);
        c.ellipse(tx, ty - 74, 52, 14, Art::Ink);
        c.ellipse(tx, ty - 74, 49, 11, Art::Gold);
        c.ellipse(tx, ty - 74, 34, 6, Art::GoldDark);
        array<Vec2> bowl = { Vec2(tx - 46, ty - 70), Vec2(tx + 46, ty - 70), Vec2(tx + 36, ty - 40), Vec2(tx + 18, ty - 28),
                             Vec2(tx + 22, ty), Vec2(tx - 22, ty), Vec2(tx - 18, ty - 28), Vec2(tx - 36, ty - 40) };
        c.polygonLine(bowl, 5, Art::Ink);
        c.polygon(bowl, Art::Gold);
        c.line(tx - 28, ty - 62, tx - 18, ty - 36, 4, Art::GoldLight);
        // The crown, on top of the tank, with jewels.
        float cy = ty - 172;
        array<Vec2> crown = { Vec2(tx - 34, cy), Vec2(tx + 34, cy), Vec2(tx + 40, cy - 38), Vec2(tx + 20, cy - 18), Vec2(tx, cy - 46),
                              Vec2(tx - 20, cy - 18), Vec2(tx - 40, cy - 38) };
        c.polygonLine(crown, 5, Art::Ink);
        c.polygon(crown, Art::Gold);
        c.rect(tx - 34, cy - 10, 68, 8, Art::GoldDark);
        c.circle(tx, cy - 6, 5, Color(0.85f, 0.1f, 0.2f));
        c.circle(tx - 20, cy - 6, 4, Color(0.2f, 0.4f, 0.95f));
        c.circle(tx + 20, cy - 6, 4, Color(0.2f, 0.75f, 0.35f));
        c.circle(tx - 40, cy - 40, 4, Art::GoldLight);
        c.circle(tx + 40, cy - 40, 4, Art::GoldLight);
        c.circle(tx, cy - 48, 4, Art::GoldLight);
        float tw = 0.5f + 0.5f * sin(Now * 2.5f);
        Art::sparkle(c, tx + 26, cy - 26, 6 + tw * 6, Color(1, 1, 0.9f, 0.5f + 0.5f * tw));
        c.pop();
        // A brass name plate on the frame's foot.
        inkRound(c, x - 40, y + h - 12, 80, 18, 4, Art::GoldLight, 2.5f);
        c.line(x - 26, y + h - 3, x + 26, y + h - 3, 3, Art::GoldDark);
    }

    // A chandelier: a chain from the ceiling, a gold body, a ring of candles and crystal drops catching the light.
    void chandelier(Canvas@ c, float x, float y, float from)
    {
        if (x + 200 < L || x - 200 > L + W) return;
        float sway = sin(Now * 0.6f) * 2;
        float top = min(from, T) ;
        // The glow it gives.
        c.blend = BlendAdd;
        c.radial(x, y, 280, 200, Color(0.13f, 0.09f, 0.03f, 1), Color(0, 0, 0, 1));
        c.blend = BlendAlpha;
        c.line(x, top, x + sway, y - 70, 7, Art::Ink);
        c.line(x, top, x + sway, y - 70, 4, Art::GoldDark);
        float bx = x + sway;
        // Candles at the back first, then the ring, then those in front.
        for (int pass = 0; pass < 2; pass++)
        {
            if (pass == 1)
            {
                c.ellipseLine(bx, y, 120, 24, 11, Art::Ink);
                c.ellipseLine(bx, y, 120, 24, 7, Art::Gold);
                c.arc(bx, y, 120, 3, 200, 330, Art::GoldLight);
                // The body.
                inkCircle(c, bx, y - 50, 16, Art::Gold, 3);
                c.ellipse(bx, y - 4, 40, 24, Art::Ink);
                c.ellipse(bx, y - 4, 36, 20, Art::Gold);
                c.ellipse(bx - 10, y - 12, 14, 6, Art::GoldLight);
                c.line(bx, y - 34, bx, y - 24, 10, Art::Ink);
                c.line(bx, y - 34, bx, y - 24, 6, Art::Gold);
                inkCircle(c, bx, y + 26, 10, Art::Gold, 3);
            }
            for (int k = 0; k < 6; k++)
            {
                float a = (float(k) * 60 + 30) * 3.14159f / 180;
                float s = sin(a);
                if ((pass == 0) != (s < 0)) continue;
                float cx = bx + cos(a) * 120, cy = y + s * 24;
                // A drop hanging from the ring.
                float d = 0.5f + 0.5f * sin(Now * 2 + float(k) * 1.3f);
                quad(c, cx, cy + 6, cx + 6, cy + 18, cx, cy + 32, cx - 6, cy + 18, Color(0.85f, 0.95f, 1, 0.9f));
                c.line(cx - 2, cy + 12, cx - 2, cy + 22, 1.5f, White);
                // The candle and its flame.
                c.rect(cx - 7, cy - 38, 14, 38, Art::Ink);
                c.rect(cx - 5, cy - 36, 10, 34, Color(1, 0.98f, 0.92f));
                c.ellipse(cx, cy - 1, 14, 5, Art::GoldDark);
                float fl = 1 + 0.15f * sin(Now * 11 + float(k) * 2.3f);
                c.ellipse(cx, cy - 48, 5, 10 * fl, Color(1, 0.6f, 0.15f));
                c.ellipse(cx, cy - 46, 2.5f, 6 * fl, Color(1, 0.95f, 0.6f));
                c.blend = BlendAdd;
                c.radial(cx, cy - 46, 26, 26, Color(0.25f, 0.17f, 0.05f, 1), Color(0, 0, 0, 1));
                c.blend = BlendAlpha;
                if (d > 0.85f) Art::sparkle(c, cx + 4, cy + 18, 8 * (d - 0.85f) / 0.15f + 2, Color(1, 1, 1, 0.9f));
            }
        }
        // Crystal strings hanging in loops under the ring.
        for (int k = 0; k < 5; k++)
        {
            float u = float(k) / 4;
            float dx = bx - 80 + u * 160;
            float l = 30 + sin(u * 3.14159f) * 34;
            c.line(dx, y + 18, dx, y + 18 + l, 1.5f, Color(0.9f, 0.95f, 1, 0.7f));
            quad(c, dx, y + 18 + l, dx + 5, y + 28 + l, dx, y + 40 + l, dx - 5, y + 28 + l, Color(0.85f, 0.95f, 1, 0.95f));
            float tw = 0.5f + 0.5f * sin(Now * 3 + float(k) * 2.1f);
            if (tw > 0.8f) Art::sparkle(c, dx, y + 30 + l, 10 * (tw - 0.8f) / 0.2f + 2, Color(1, 1, 1, 0.9f));
        }
    }
}
