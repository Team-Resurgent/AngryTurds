// The things a level can have besides a fort: mud, water, currents and vents, wind, ropes, hinges, moving platforms,
// pipes, grates, lanterns in the dark, planets and black holes, an airlock, gravity that flips or switches on, rats,
// and a bear. Mixed into the game screen, whose turds, blocks and enemies it moves.

const int ZoneMud = 0, ZoneCurrent = 1, ZoneVent = 2, ZoneBleach = 3;

class Zone
{
    int kind;
    float x0, x1, y0, y1;      // in the world
    Vec2 push;                 // units a second, each second
    bool on = true;
    Block@ toggle;             // knocked or broken, it turns the zone off
    Enemy@ owner;              // a Hand Dryer: off when its switch is hit
    float age = 0;
}

class Hang
{
    Entity@ thing;
    Vec2 anchor;
    bool cut = false;
}

class Mover
{
    Block@ block;
    Vec2 base, travel;
    float period, phase;
}

class Pipe
{
    Vec2 inAt, outAt, outVelocity;
    float cool = 0;
}

class Pull
{
    Vec2 at;
    float strength, radius, size;
    bool eats;
}

class Light
{
    Vec2 at;
    float radius;
    Block@ on;
    Vec2 start;
    bool gone = false;
    Color color;
}

class Rat
{
    Entity@ body;
    float dir;
}

mixin class Props
{
    array<Zone@> zones;
    array<Hang@> hangs;
    array<Mover@> movers;
    array<Pipe@> pipes;
    array<Pull@> pulls;
    array<Light@> lights;
    array<Rat@> rats;
    float waterY = 1e9f, waterX0 = -1e9f, waterX1 = 1e9f, waterRise = 0, waterTop = -1e9f;
    Vec2 wind;
    float gravityScale = 1;
    float flipEvery = 0, flipTime = 0;
    bool flipped = false;
    float gravityOnAt = -1;    // seconds after the first shot that gravity comes on
    float firstShotAt = -1;
    Block@ airlockButton;
    float airlockOpen = 0;     // seconds left open
    bool airlockUsed = false;
    float ratEvery = 0, ratTime = 0;
    float bearX = -1e9f;
    float bearChew = 0;
    float darkness = 0;        // 0 none, to 0.9 night
    Texture@ lightMap;
    float submergedCheck = 0;

    void clearProps()
    {
        zones.resize(0);
        hangs.resize(0);
        movers.resize(0);
        pipes.resize(0);
        pulls.resize(0);
        lights.resize(0);
        for (uint i = 0; i < rats.length(); i++) rats[i].body.destroy();
        rats.resize(0);
        waterY = 1e9f; waterX0 = -1e9f; waterX1 = 1e9f; waterRise = 0; waterTop = -1e9f;
        wind = Vec2();
        gravityScale = 1;
        flipEvery = 0; flipTime = 0; flipped = false;
        gravityOnAt = -1; firstShotAt = -1;
        @airlockButton = null;
        airlockOpen = 0; airlockUsed = false;
        ratEvery = 0; ratTime = 0;
        bearX = -1e9f;
        darkness = 0;
    }

    float gravityNow()
    {
        return Gravity * gravityScale * (flipped ? -1.0f : 1.0f);
    }

    void applyGravity()
    {
        Scene::gravity = Vec2(0, gravityNow());
    }

    bool inWater(const Vec2 &in at)
    {
        return at.y > waterY && at.x > waterX0 && at.x < waterX1;
    }

    // ---------------------------------------------------------------- each frame

    void props(float dt)
    {
        // Gravity that flips, or switches on after the first shot.
        if (flipEvery > 0 && firstShotAt >= 0)
        {
            flipTime += dt;
            if (flipTime > flipEvery)
            {
                flipTime = 0;
                flipped = !flipped;
                applyGravity();
                popup(flipped ? "GRAVITY FLIP!" : "AND BACK!", cam + Vec2(0, -150), Color(0.6f, 0.9f, 1), 1.2f);
                creak.play(0.5f, 0, 0.6f);
            }
        }
        if (gravityOnAt >= 0 && firstShotAt >= 0 && levelTime - firstShotAt > gravityOnAt && gravityScale < 0.99f)
        {
            gravityScale = 1;
            applyGravity();
            popup("RE-ENTRY!", cam + Vec2(0, -150), Color(1, 0.6f, 0.3f), 1.3f);
            shake = max(shake, 0.6f);
            for (uint i = 0; i < blocks.length(); i++) if (!blocks[i].fixed) blocks[i].body.gravity = 1;
            for (uint i = 0; i < enemies.length(); i++) if (enemies[i].body.mass > 0) enemies[i].body.gravity = 1;
        }

        // Moving platforms: along a line and back, smoothly; what stands on them goes along.
        for (uint i = 0; i < movers.length(); i++)
        {
            Mover@ m = movers[i];
            if (m.block.body is null || !m.block.body.alive) continue;
            float t = levelTime * 6.2831853f / m.period + m.phase;
            Vec2 to = m.base + m.travel * (0.5f - 0.5f * cos(t));
            m.block.body.velocity = (to - m.block.body.position) / max(dt, 0.001f);
            m.block.body.position = to;
        }

        if (waterRise > 0 && firstShotAt >= 0 && waterY > waterTop) waterY = max(waterTop, waterY - waterRise * dt);

        array<Entity@> bodies;
        array<float> sizes;
        array<bool> floaty;
        gather(bodies, sizes, floaty);
        submergedCheck += dt;
        for (uint i = 0; i < bodies.length(); i++)
        {
            Entity@ e = bodies[i];
            if (!e.alive) continue;
            Vec2 at = e.position;
            Vec2 v = e.velocity;
            for (uint z = 0; z < zones.length(); z++)
            {
                Zone@ zone = zones[z];
                if (!zone.on || at.x < zone.x0 || at.x > zone.x1 || at.y < zone.y0 || at.y > zone.y1) continue;
                if (zone.kind == ZoneMud) v = v * max(0.0f, 1 - 5 * dt);
                else if (zone.kind == ZoneCurrent || zone.kind == ZoneVent) v += zone.push * dt * (sizes[i] < 15 ? 1.4f : 1.0f);
            }
            if (inWater(at))
            {
                float depth = clamp((at.y - waterY) / 40, 0, 1);
                if (floaty[i]) v.y -= gravityNow() * 2.1f * depth * dt;
                v = v * max(0.0f, 1 - 2.2f * dt);
            }
            if (wind.lengthSquared() > 0) v += wind * dt * (sizes[i] < 15 ? 1.5f : 0.6f);
            for (uint p = 0; p < pulls.length(); p++)
            {
                Pull@ pull = pulls[p];
                Vec2 d = pull.at - at;
                float far = d.length();
                if (far < pull.radius && far > 1) v += d / far * pull.strength * dt * (1 - far / pull.radius * 0.6f);
            }
            e.velocity = v;
        }

        // The airlock: open, everything goes out of it, to the right.
        if (airlockButton !is null && !airlockUsed && (!airlockButton.body.alive || airlockButton.health < airlockButton.most))
        {
            airlockUsed = true;
            airlockOpen = 3;
            popup("AIRLOCK OPEN!", Vec2(right - 100, Ground - 300), Color(1, 0.5f, 0.3f), 1.4f);
            flushing.play(0.8f, 0.6f, 0.5f);
            shake = max(shake, 0.8f);
        }
        if (airlockOpen > 0)
        {
            airlockOpen -= dt;
            for (uint i = 0; i < bodies.length(); i++)
                if (bodies[i].alive) bodies[i].velocity = bodies[i].velocity + Vec2(1600, -120) * dt;
        }

        // Black holes eat what comes too close.
        for (uint p = 0; p < pulls.length(); p++)
        {
            Pull@ pull = pulls[p];
            if (!pull.eats) continue;
            for (int i = int(enemies.length()) - 1; i >= 0; i--)
                if (enemies[uint(i)].body.position.distance(pull.at) < pull.size + enemies[uint(i)].radius * 0.5f && !enemies[uint(i)].boss) knockOut(uint(i));
            for (int i = int(blocks.length()) - 1; i >= 0; i--)
                if (!blocks[uint(i)].fixed && blocks[uint(i)].body.position.distance(pull.at) < pull.size) smash(uint(i), pull.at);
            for (int i = int(turds.length()) - 1; i >= 0; i--)
                if (turds[uint(i)].body.position.distance(pull.at) < pull.size)
                {
                    turds[uint(i)].body.destroy();
                    turds.removeAt(uint(i));
                    pop.play(0.5f, 0, 0.5f);
                }
        }

        // Pipes: in at one end, out of the other.
        for (uint p = 0; p < pipes.length(); p++)
        {
            Pipe@ pipe = pipes[p];
            pipe.cool -= dt;
            if (pipe.cool > 0) continue;
            for (uint i = 0; i < turds.length(); i++)
            {
                Turd@ t = turds[i];
                if (t.body.position.distance(pipe.inAt) < 42)
                {
                    t.body.position = pipe.outAt;
                    t.body.velocity = pipe.outVelocity;
                    pipe.cool = 0.4f;
                    flushing.play(0.5f, 0, 1.6f);
                    Scene::burst("spray", pipe.outAt, 16);
                    break;
                }
            }
        }

        // Ropes: a turd flying through one cuts it.
        for (uint h = 0; h < hangs.length(); h++)
        {
            Hang@ hang = hangs[h];
            if (hang.cut) continue;
            if (hang.thing is null || !hang.thing.alive) { hang.cut = true; continue; }
            for (uint i = 0; i < turds.length(); i++)
            {
                Turd@ t = turds[i];
                if (t.resting) continue;
                if (distanceToLine(t.body.position, hang.anchor, hang.thing.position) < t.radius * 0.8f + 3)
                {
                    hang.cut = true;
                    Scene::unjoin(hang.thing);
                    hang.thing.gravity = 1;
                    creak.play(0.6f, 0, 2.2f);
                    popup("SNIP!", hang.anchor.lerp(hang.thing.position, 0.5f), Art::Cream, 0.9f);
                    break;
                }
            }
        }

        // Lights go out when their lantern falls.
        for (uint l = 0; l < lights.length(); l++)
        {
            Light@ light = lights[l];
            if (light.on is null || light.gone) continue;
            if (!light.on.body.alive || light.on.body.position.distance(light.start) > 90)
            {
                light.gone = true;
                pop.play(0.4f, 0, 0.6f);
            }
            else light.at = light.on.body.position;
        }

        // Rats run across, knocking things.
        if (ratEvery > 0)
        {
            ratTime += dt;
            if (ratTime > ratEvery && mode == Flying)
            {
                ratTime = 0;
                Rat r;
                r.dir = 1;
                @r.body = Scene::spawn(Vec2(right - 700, Ground - 12));
                r.body.circle(12);
                r.body.mass = 1.5f;
                r.body.gravity = 1;
                r.body.friction = 0.2f;
                rats.insertLast(r);
            }
        }
        for (int i = int(rats.length()) - 1; i >= 0; i--)
        {
            Rat@ r = rats[uint(i)];
            r.body.velocity = Vec2(r.dir * 420, r.body.velocity.y);
            r.body.rotation = 0;
            if (r.body.position.x > right + 200) { r.body.destroy(); rats.removeAt(uint(i)); }
        }

        // The bear eats whatever lands near it.
        if (bearX > -1e8f)
        {
            bearChew = max(0.0f, bearChew - dt);
            for (int i = int(enemies.length()) - 1; i >= 0; i--)
                if (abs(enemies[uint(i)].body.position.x - bearX) < 90 && enemies[uint(i)].body.position.y > Ground - 60 && !enemies[uint(i)].boss)
                {
                    bearChew = 1;
                    popup("CHOMP!", Vec2(bearX, Ground - 200), Color(1, 0.6f, 0.3f), 1.2f);
                    knockOut(uint(i));
                }
            for (int i = int(blocks.length()) - 1; i >= 0; i--)
                if (!blocks[uint(i)].fixed && abs(blocks[uint(i)].body.position.x - bearX) < 90 && blocks[uint(i)].body.position.y > Ground - 50)
                {
                    bearChew = 1;
                    smash(uint(i), blocks[uint(i)].body.position);
                }
        }

        // What is under water long enough drowns: enemies that sink.
        if (submergedCheck > 0.5f)
        {
            submergedCheck = 0;
            for (int i = int(enemies.length()) - 1; i >= 0; i--)
            {
                Enemy@ e = enemies[uint(i)];
                if (e.boss || e.foe == Dryer) continue;
                if (inWater(e.body.position + Vec2(0, -e.radius))) e.wet += 0.5f;
                else e.wet = 0;
                if (e.wet >= 1.5f) { popup("GLUG!", e.body.position, Color(0.6f, 0.85f, 1), 1); knockOut(uint(i)); }
            }
        }
        for (uint z = 0; z < zones.length(); z++)
        {
            Zone@ zone = zones[z];
            zone.age += dt;
            if (zone.toggle !is null && zone.on && (!zone.toggle.body.alive || zone.toggle.health < zone.toggle.most * 0.95f))
            {
                zone.on = false;
                popup("SWITCHED OFF!", zone.toggle.home + Vec2(0, -40), Color(0.6f, 1, 0.5f), 1);
                pop.play(0.6f, 0, 0.8f);
            }
            if (zone.kind == ZoneBleach && zone.on)
            {
                // Bleach dissolves turds that come to rest in it.
                for (int i = int(turds.length()) - 1; i >= 0; i--)
                {
                    Turd@ t = turds[uint(i)];
                    Vec2 at = t.body.position;
                    if (t.resting && at.x > zone.x0 && at.x < zone.x1 && at.y > zone.y0 - 40)
                    {
                        Scene::burst("foam", at, 20);
                        pop.play(0.5f, 0, 0.7f);
                        popup("FIZZ!", at, Color(0.7f, 0.9f, 1), 0.9f);
                        t.body.destroy();
                        turds.removeAt(uint(i));
                    }
                }
            }
        }
    }

    float distanceToLine(const Vec2 &in p, const Vec2 &in a, const Vec2 &in b)
    {
        Vec2 ab = b - a;
        float len = ab.lengthSquared();
        float t = len > 0 ? clamp((p - a).dot(ab) / len, 0, 1) : 0.0f;
        return p.distance(a + ab * t);
    }

    // Everything that moves, how big, and whether it floats.
    void gather(array<Entity@>@ bodies, array<float>@ sizes, array<bool>@ floaty)
    {
        for (uint i = 0; i < turds.length(); i++)
        {
            bodies.insertLast(turds[i].body);
            sizes.insertLast(turds[i].radius);
            floaty.insertLast(turds[i].kind == Floater || turds[i].kind == Golden);
        }
        for (uint i = 0; i < blocks.length(); i++)
            if (!blocks[i].fixed && blocks[i].body.mass > 0)
            {
                bodies.insertLast(blocks[i].body);
                sizes.insertLast(max(blocks[i].w, blocks[i].h));
                floaty.insertLast(Stuffs::floats(blocks[i].stuff));
            }
        for (uint i = 0; i < enemies.length(); i++)
            if (enemies[i].body.mass > 0 && !enemies[i].boss)
            {
                bodies.insertLast(enemies[i].body);
                sizes.insertLast(enemies[i].radius);
                floaty.insertLast(false);
            }
        for (uint i = 0; i < chunks.length(); i++)
        {
            bodies.insertLast(chunks[i].body);
            sizes.insertLast(4);
            floaty.insertLast(false);
        }
    }

    // ---------------------------------------------------------------- drawing

    // Behind the fort: mud on the floor, the bear, pipes' mouths, planets and black holes, currents.
    void propsBehind(Canvas@ c)
    {
        for (uint z = 0; z < zones.length(); z++)
        {
            Zone@ zone = zones[z];
            if (zone.kind == ZoneMud)
            {
                float w = zone.x1 - zone.x0;
                c.ellipse(zone.x0 + w * 0.5f, Ground + 4, w * 0.55f + 3, 16, Art::Ink);
                c.ellipse(zone.x0 + w * 0.5f, Ground + 4, w * 0.55f, 13, Color(0.36f, 0.24f, 0.12f));
                c.ellipse(zone.x0 + w * 0.45f, Ground, w * 0.4f, 6, Color(0.5f, 0.36f, 0.2f));
                for (int k = 0; k < 4; k++)
                {
                    float t = fraction(levelTime * 0.4f + float(k) * 0.27f);
                    c.ring(zone.x0 + w * (0.2f + 0.2f * float(k)), Ground + 2, 3 + t * 6, 1.5f, Color(0.25f, 0.15f, 0.07f, 1 - t));
                }
            }
            else if (zone.kind == ZoneCurrent && zone.on)
            {
                // Streaks running the way it flows.
                Vec2 d = zone.push.normalized();
                for (int k = 0; k < 14; k++)
                {
                    float fx = fraction(float(k) * 0.618f), fy = fraction(float(k) * 0.381f + 0.2f);
                    float t = fraction(levelTime * 0.6f + fx);
                    Vec2 p = Vec2(zone.x0 + (zone.x1 - zone.x0) * t, zone.y0 + (zone.y1 - zone.y0) * fy);
                    c.line(p.x, p.y, p.x - d.x * 30, p.y - d.y * 30, 2, Color(1, 1, 1, 0.25f * sin(t * 3.14159f)));
                }
            }
            else if (zone.kind == ZoneVent && zone.on)
            {
                Vec2 d = zone.push.normalized();
                for (int k = 0; k < 10; k++)
                {
                    float fx = fraction(float(k) * 0.618f), fy = fraction(float(k) * 0.381f);
                    float t = fraction(levelTime * 1.4f + fx);
                    Vec2 p = Vec2(zone.x0 + (zone.x1 - zone.x0) * (d.x != 0 ? (d.x > 0 ? t : 1 - t) : fy), zone.y0 + (zone.y1 - zone.y0) * (d.y != 0 ? (d.y > 0 ? t : 1 - t) : fy));
                    c.line(p.x, p.y, p.x - d.x * 24, p.y - d.y * 24, 2.5f, Color(0.85f, 0.95f, 1, 0.45f * sin(t * 3.14159f)));
                }
            }
            else if (zone.kind == ZoneBleach)
            {
                float w = zone.x1 - zone.x0;
                c.ellipse(zone.x0 + w * 0.5f, Ground + 2, w * 0.5f, 7, Color(0.6f, 0.85f, 1, 0.75f));
                c.ellipse(zone.x0 + w * 0.4f, Ground, w * 0.25f, 2.5f, Color(1, 1, 1, 0.7f));
            }
        }
        for (uint p = 0; p < pulls.length(); p++)
        {
            Pull@ pull = pulls[p];
            if (pull.eats)
            {
                // A black hole: a swirling disc and a dark middle.
                c.blend = BlendAdd;
                c.radial(pull.at.x, pull.at.y, pull.size * 4, pull.size * 4, Color(0.5f, 0.25f, 0.8f, 0.5f), Color(0.2f, 0.1f, 0.4f, 0));
                c.blend = BlendAlpha;
                for (int k = 0; k < 3; k++)
                    c.arc(pull.at.x, pull.at.y, pull.size * (1.6f + float(k) * 0.6f), 4, levelTime * 120 + float(k) * 120, levelTime * 120 + float(k) * 120 + 200, Color(0.8f, 0.6f, 1, 0.5f));
                c.circle(pull.at.x, pull.at.y, pull.size, Color(0.02f, 0.01f, 0.05f));
            }
            else
            {
                // A little planet with a ring of pull round it.
                c.ring(pull.at.x, pull.at.y, pull.radius, 2, Color(0.6f, 0.8f, 1, 0.12f));
                c.circle(pull.at.x, pull.at.y, pull.size + 3, Art::Ink);
                c.circle(pull.at.x, pull.at.y, pull.size, Color(0.35f, 0.55f, 0.85f));
                c.ellipse(pull.at.x - pull.size * 0.2f, pull.at.y + pull.size * 0.1f, pull.size * 0.45f, pull.size * 0.3f, Color(0.3f, 0.7f, 0.35f));
                c.ellipse(pull.at.x + pull.size * 0.35f, pull.at.y - pull.size * 0.35f, pull.size * 0.25f, pull.size * 0.15f, Color(0.3f, 0.7f, 0.35f));
                c.circle(pull.at.x - pull.size * 0.35f, pull.at.y - pull.size * 0.4f, pull.size * 0.2f, Color(1, 1, 1, 0.35f));
            }
        }
        for (uint p = 0; p < pipes.length(); p++)
        {
            pipeMouth(c, pipes[p].inAt, true);
            pipeMouth(c, pipes[p].outAt, false);
        }
        if (bearX > -1e8f) bear(c);
    }

    void pipeMouth(Canvas@ c, const Vec2 &in at, bool entrance)
    {
        c.circle(at.x, at.y, 46, Art::Ink);
        c.circle(at.x, at.y, 42, Color(0.45f, 0.5f, 0.45f));
        c.circle(at.x, at.y, 32, Color(0.08f, 0.1f, 0.08f));
        c.arc(at.x, at.y, 38, 4, 200, 260, Color(1, 1, 1, 0.3f));
        if (entrance)
        {
            float t = fraction(levelTime);
            c.ring(at.x, at.y, 32 * (1 - t), 2, Color(0.5f, 0.9f, 0.5f, t));
        }
    }

    void bear(Canvas@ c)
    {
        // A hungry bear in the trees, mouth opening as it eats.
        float x = bearX, y = Ground;
        float chew = bearChew > 0 ? abs(sin(bearChew * 20)) : 0.0f;
        Color fur(0.35f, 0.22f, 0.12f), light(0.5f, 0.34f, 0.2f);
        c.ellipse(x, y - 90, 80, 95, Art::Ink);
        c.ellipse(x, y - 90, 76, 91, fur);
        c.circle(x, y - 205, 55, Art::Ink);
        c.circle(x, y - 205, 51, fur);
        c.circle(x - 42, y - 248, 18, fur);
        c.circle(x + 42, y - 248, 18, fur);
        c.ellipse(x, y - 185, 26, 18 + chew * 10, light);
        c.ellipse(x, y - 178 + chew * 6, 16, 4 + chew * 12, Color(0.3f, 0.05f, 0.05f));
        c.circle(x - 18, y - 218, 7, White);
        c.circle(x + 18, y - 218, 7, White);
        c.circle(x - 16, y - 216, 3.5f, Black);
        c.circle(x + 20, y - 216, 3.5f, Black);
        c.circle(x, y - 196, 7, Art::Ink);
        // Drool.
        c.line(x + 10, y - 172, x + 12, y - 150 + sin(levelTime * 3) * 6, 3, Color(0.7f, 0.85f, 1, 0.6f));
    }

    // In front: ropes, water, the airlock door, rats.
    void propsFront(Canvas@ c)
    {
        for (uint h = 0; h < hangs.length(); h++)
        {
            Hang@ hang = hangs[h];
            c.circle(hang.anchor.x, hang.anchor.y, 6, Art::Ink);
            c.circle(hang.anchor.x, hang.anchor.y, 4, Color(0.7f, 0.72f, 0.75f));
            if (hang.cut || hang.thing is null || !hang.thing.alive) continue;
            Vec2 to = hang.thing.position;
            c.line(hang.anchor.x, hang.anchor.y, to.x, to.y, 4.5f, Art::Ink);
            c.line(hang.anchor.x, hang.anchor.y, to.x, to.y, 2.5f, Color(0.85f, 0.75f, 0.55f));
        }
        for (uint i = 0; i < rats.length(); i++)
        {
            Vec2 p = rats[i].body.position;
            float run = sin(levelTime * 30) * 3;
            c.line(p.x - 14, p.y + 2, p.x - 34, p.y - 4 + run, 2.5f, Color(0.85f, 0.55f, 0.6f));
            c.ellipse(p.x, p.y, 17, 11, Art::Ink);
            c.ellipse(p.x, p.y, 15, 9, Color(0.45f, 0.42f, 0.45f));
            c.circle(p.x + 13, p.y - 3, 8, Color(0.45f, 0.42f, 0.45f));
            c.circle(p.x + 9, p.y - 11, 5, Color(0.85f, 0.55f, 0.6f));
            c.circle(p.x + 16, p.y - 5, 1.8f, Black);
            c.circle(p.x + 21, p.y - 2, 2, Color(0.85f, 0.4f, 0.5f));
            c.line(p.x - 6, p.y + 8, p.x - 6 + run, p.y + 13, 2, Art::Ink);
            c.line(p.x + 6, p.y + 8, p.x + 6 - run, p.y + 13, 2, Art::Ink);
        }
        if (waterY < 1e8f)
        {
            float x0 = max(waterX0, cam.x - 760 / zoom), x1 = min(waterX1, cam.x + 760 / zoom);
            if (x1 > x0)
            {
                float bottom = Ground + 400;
                array<Vec2> surface;
                for (float x = x0; x <= x1 + 1; x += 20)
                    surface.insertLast(Vec2(min(x, x1), waterY + sin(x * 0.03f + levelTime * 2.5f) * 4));
                array<Vec2> body = surface;
                body.insertLast(Vec2(x1, bottom));
                body.insertLast(Vec2(x0, bottom));
                c.polygon(body, Color(0.25f, 0.55f, 0.75f, 0.42f));
                c.polyline(surface, 3, Color(0.85f, 0.97f, 1, 0.8f));
                for (int k = 0; k < 6; k++)
                {
                    float x = x0 + fraction(float(k) * 0.618f + levelTime * 0.03f) * (x1 - x0);
                    c.line(x, waterY + 14, x + 26, waterY + 14, 2, Color(1, 1, 1, 0.3f));
                }
            }
        }
        if (airlockButton !is null)
        {
            // The airlock at the right: a hatch with hazard stripes, open when used.
            float x = right + 80, open = airlockOpen > 0 ? 1.0f : (airlockUsed ? 0.6f : 0.0f);
            c.rect(x - 4, Ground - 420, 80, 420, Art::Ink);
            c.rect(x, Ground - 416, 72, 412, Color(0.35f, 0.38f, 0.42f));
            c.rect(x + 8, Ground - 408 - open * 300, 56, 396, Color(0.55f, 0.58f, 0.62f));
            for (int k = 0; k < 8; k++)
                c.polygon(Cast::quad(Vec2(x + 8, Ground - 60 + float(k) * 0 - open * 300), Vec2(x + 64, Ground - 60 - open * 300), Vec2(x + 64, Ground - 40 - open * 300), Vec2(x + 8, Ground - 40 - open * 300)), k % 2 == 0 ? Color(1, 0.8f, 0.1f) : Art::Ink);
            if (airlockOpen > 0)
            {
                c.blend = BlendAdd;
                c.radial(x + 36, Ground - 200, 120, 220, Color(0.4f, 0.4f, 0.8f, 0.4f), Color(0, 0, 0, 0));
                c.blend = BlendAlpha;
            }
        }
    }

    // The dark: a picture of the light, drawn over the screen as a shade; lanterns and lights make holes in it.
    void propsDark(Canvas@ c)
    {
        if (darkness <= 0) return;
        if (lightMap is null) @lightMap = Assets::picture(320, 180);
        float dark = 1 - darkness;
        if (c.beginPicture(lightMap, Color(dark, dark * 1.05f, dark * 1.4f, 1)))
        {
            c.blend = BlendAdd;
            for (uint l = 0; l < lights.length(); l++)
            {
                Light@ light = lights[l];
                if (light.gone) continue;
                Vec2 s = (light.at - cam) * zoom * 0.25f + Vec2(160, 90);
                float r = light.radius * zoom * 0.25f * (0.95f + 0.05f * sin(levelTime * 9 + float(l)));
                c.radial(s.x, s.y, r, r, light.color, Color(0, 0, 0, 0));
            }
            // The turds glow a little, so you can see where they go.
            for (uint i = 0; i < turds.length(); i++)
            {
                Vec2 s = (turds[i].body.position - cam) * zoom * 0.25f + Vec2(160, 90);
                c.radial(s.x, s.y, 22 * zoom, 22 * zoom, Color(0.5f, 0.45f, 0.3f), Color(0, 0, 0, 0));
            }
            Vec2 sling = (anchor - cam) * zoom * 0.25f + Vec2(160, 90);
            c.radial(sling.x, sling.y, 45 * zoom, 45 * zoom, Color(0.5f, 0.45f, 0.35f), Color(0, 0, 0, 0));
            c.blend = BlendAlpha;
            c.endPicture();
        }
        c.blend = BlendMultiply;
        c.image(lightMap, 0, 0, 1280, 720);
        c.blend = BlendAlpha;
        // A warm glow over each light.
        c.blend = BlendAdd;
        for (uint l = 0; l < lights.length(); l++)
        {
            Light@ light = lights[l];
            if (light.gone) continue;
            Vec2 s = (light.at - cam) * zoom + Vec2(640, 360);
            c.radial(s.x, s.y, 50 * zoom, 50 * zoom, Color(light.color.r * 0.3f, light.color.g * 0.25f, light.color.b * 0.1f, 1), Color(0, 0, 0, 0));
        }
        c.blend = BlendAlpha;
    }
}
