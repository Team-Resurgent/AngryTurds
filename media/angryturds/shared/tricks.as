// Each turd's body and its trick, done with a click or Accept while it flies. Mixed into the game screen.

mixin class Tricks
{
    // How big each turd is.
    float radiusOf(Kind k)
    {
        switch (k)
        {
        case Nugget: return 12;
        case Skidmark: return 18;
        case BeanBomb: return 26;
        case Sticky: return 20;
        case Floater: return 20;
        case Kernel: return 6;
        case MegaDump: return 38;
        case Runny: return 20;
        case Drop: return 6;
        case Rabbit: return 18;
        case Pellet: return 9;
        case Boomerang: return 18;
        }
        return 22;
    }

    // How much harder than its weight says each one hits.
    float hitsAs(Kind k)
    {
        switch (k)
        {
        case Nugget: return 1.0f;
        case Skidmark: return 1.2f;
        case BeanBomb: return 0.8f;
        case Sticky: return 0.8f;
        case Kernel: return 2.5f;
        case MegaDump: return 1.4f;
        case Drop: return 0.5f;
        case Pellet: return 0.8f;
        case Golden: return 3.0f;
        }
        return 1.0f;
    }

    // Small enough to go through grates, and to pass one another without piling up.
    bool isTiny(Kind k)
    {
        return k == Nugget || k == Kernel || k == Drop || k == Pellet;
    }

    // A turd's body: a soft skin for the swirls, the Nuggets' little ones and Runny Ronnie; rigid for the rest.
    void makeBody(Turd@ t, const Vec2 &in at, const Vec2 &in velocity)
    {
        @t.body = Scene::spawn(at);
        t.body.gravity = 1;
        t.body.friction = 0.7f;
        Kind k = t.kind;
        if (k == BigBrown || k == BeanBomb || k == Golden || k == MegaDump || k == Floater)
        {
            float stiff = k == MegaDump ? 0.55f : 0.32f;
            float mass = k == MegaDump ? 12.0f : (k == Floater ? 1.5f : 3.0f);
            t.soft = t.body.softOutline(swirlOutline(t.radius), mass, stiff, 1.04f, t.radius * 0.2f);
            if (t.soft)
            {
                array<Vec2>@ skin = t.body.softPoints();
                t.left1 = nearestPoint(skin, at + Vec2(-0.76f, 0.12f) * t.radius);
                t.right1 = nearestPoint(skin, at + Vec2(0.76f, 0.12f) * t.radius);
                t.left2 = nearestPoint(skin, at + Vec2(-0.5f, -0.35f) * t.radius);
                t.right2 = nearestPoint(skin, at + Vec2(0.5f, -0.35f) * t.radius);
            }
        }
        else if (k == Nugget)
            t.soft = t.body.softBall(t.radius, 1, 0.4f, 1.02f, 14);
        else if (k == Runny)
            t.soft = t.body.softBall(t.radius, 2, 0.12f, 1.0f, 20);
        if (!t.soft)
        {
            if (k == Skidmark) t.body.box(t.radius * 2.7f, t.radius);
            else t.body.circle(t.radius);
            float mass = 3.0f;
            if (k == Nuggets) mass = 2.4f;
            else if (k == Skidmark || k == Boomerang) mass = 2;
            else if (k == Sticky || k == Corny) mass = 2.5f;
            else if (k == Kernel) mass = 0.35f;
            else if (k == Drop) mass = 0.25f;
            else if (k == Pellet) mass = 0.45f;
            else if (k == Rabbit) mass = 3.5f;
            t.body.mass = mass;
            if (k != Skidmark) t.body.spin = random(-200, 200);
            if (k == Skidmark) t.body.friction = 0.3f;
        }
        if (k == Floater) t.body.gravity = 0.4f;
        // Small ones go through grates (group 1) and through each other (group 2).
        if (isTiny(k))
        {
            t.body.passes = (1 << 1) | (1 << 2);
            if (!t.soft) t.body.circle(t.radius, 2);
        }
        t.body.velocity = velocity;
    }

    Turd@ spawnTurd(Kind k, const Vec2 &in at, const Vec2 &in velocity)
    {
        Turd t;
        t.kind = k;
        t.radius = radiusOf(k);
        t.tricked = true;
        makeBody(t, at, velocity);
        turds.insertLast(t);
        return t;
    }

    // Whether this kind has a trick at all.
    bool hasTrick(Kind k)
    {
        return k != BigBrown && k != Nugget && k != Kernel && k != Drop && k != Pellet && k != Golden;
    }

    // The trick of the first turd in flight that hasn't done it yet.
    void trick()
    {
        for (uint i = 0; i < turds.length(); i++)
        {
            Turd@ t = turds[i];
            if (t.tricked || !hasTrick(t.kind) || t.flown < 0.05f) continue;
            // Sticky Ricky's is his bang, after he has stuck, or in the air.
            if (t.resting && t.kind != Sticky) continue;
            t.tricked = true;
            Vec2 at = t.body.position, v = t.body.velocity;
            Vec2 ahead = v.lengthSquared() > 1 ? v.normalized() : Vec2(1, 0);
            if (t.kind == Nuggets)
            {
                t.body.destroy();
                turds.removeAt(i);
                for (int k = -1; k <= 1; k++)
                {
                    Turd@ n = spawnTurd(Nugget, at + ahead.perpendicular() * float(k) * 16, v.rotated(float(k) * 12) * 1.05f);
                    n.flown = t.flown;
                }
                pop.play(0.6f);
                farts[0].play(0.6f, 0, 1.8f);
                Scene::burst("sparkle", at, 12);
            }
            else if (t.kind == Skidmark)
            {
                // A dash forward, leaving a slippery trail.
                t.body.velocity = ahead * max(v.length() * 2.2f, 900.0f);
                t.dashing = 1.2f;
                farts[2].play(0.8f, 0, 1.6f);
                Scene::burst("stink", at, 14);
                popup("ZOOM!", at + Vec2(0, -40), Art::Cream, 0.9f);
            }
            else if (t.kind == BeanBomb)
            {
                blast(at, 170, 9000, 0.9f, true);
                farts[6].play(1, 0, 0.8f);
                popup("PFFFRRRT!", at + Vec2(0, -60), Color(0.7f, 1, 0.3f), 1.3f);
            }
            else if (t.kind == Sticky)
            {
                blast(at, 115, 6500, 1.1f, false);
                Scene::unjoin(t.body);
                t.body.destroy();
                turds.removeAt(i);
                splats[2].play(1, 0, 0.7f);
                popup("SPLODGE!", at + Vec2(0, -50), Color(1, 0.6f, 0.3f), 1.2f);
                for (int k = 0; k < 10; k++) chunk(at, Vec2(random(-1, 1), random(-1, 0.3f)) * random(300, 700), random(4, 8));
            }
            else if (t.kind == Floater)
            {
                // Bobs up, then drops like a stone.
                t.floatTime = 0.6f;
                t.body.gravity = -0.6f;
                pop.play(0.5f, 0, 1.4f);
            }
            else if (t.kind == Corny)
            {
                for (int k = 0; k < 6; k++)
                {
                    Turd@ n = spawnTurd(Kernel, at + ahead * (t.radius + 8), ahead.rotated(random(-9, 9)) * random(1200, 1500));
                    n.pierce = 2;
                    n.flown = t.flown;
                }
                t.body.velocity = v * 0.6f;
                farts[1].play(0.8f, 0, 2.2f);
                popup("POP POP POP!", at + Vec2(0, -50), Color(1, 0.85f, 0.25f), 1);
            }
            else if (t.kind == MegaDump)
            {
                t.body.gravity = 3;
                t.heavy = true;
                farts[6].play(0.9f, 0, 0.5f);
                popup("OOF!", at + Vec2(0, -60), Art::Cream, 1.2f);
            }
            else if (t.kind == Runny)
            {
                t.body.destroy();
                turds.removeAt(i);
                for (int k = 0; k < 18; k++)
                    spawnTurd(Drop, at + Vec2(random(-14, 14), random(-14, 14)), v.rotated(random(-14, 14)) * random(0.8f, 1.1f));
                splats[1].play(0.9f, 0, 0.8f);
                popup("SPLOOSH!", at + Vec2(0, -50), Color(0.8f, 0.55f, 0.3f), 1.1f);
            }
            else if (t.kind == Rabbit)
            {
                t.body.destroy();
                turds.removeAt(i);
                for (int k = 0; k < 10; k++)
                    spawnTurd(Pellet, at + Vec2(random(-12, 12), random(-12, 12)), v.rotated(random(-16, 16)) * random(0.85f, 1.1f));
                pop.play(0.6f, 0, 0.7f);
                popup("SCATTER!", at + Vec2(0, -50), Art::Cream, 1);
            }
            else if (t.kind == Boomerang)
            {
                t.turning = 0.85f;
                t.turnWay = v.x > 0 ? -1.0f : 1.0f;
                farts[3].play(0.7f, 0, 1.4f);
                popup("COMING BACK!", at + Vec2(0, -50), Art::Cream, 1);
            }
            return;
        }
    }

    // What the tricks do as time goes on.
    void tricks(float dt)
    {
        for (uint i = 0; i < turds.length(); i++)
        {
            Turd@ t = turds[i];
            if (t.floatTime > 0)
            {
                t.floatTime -= dt;
                if (t.floatTime <= 0) t.body.gravity = 3;
            }
            if (t.turning > 0)
            {
                // Curves round and comes back.
                t.turning -= dt;
                t.body.velocity = t.body.velocity.rotated(t.turnWay * 230 * dt);
            }
            if (t.dashing > 0)
            {
                t.dashing -= dt;
                t.skidTrail -= dt;
                if (t.skidTrail <= 0)
                {
                    t.skidTrail = 0.03f;
                    slicks.insertLast(t.body.position);
                }
            }
            // A stuck Sticky Ricky goes off by himself after a while, if nobody sets him off.
            if (t.kind == Sticky && t.stuck && !t.tricked)
            {
                t.stuckFor += dt;
                if (t.stuckFor > (autoplay ? 0.6f : 6.0f)) trick();
            }
        }
        // Skidmark's trail makes what it went over slippery for a while.
        if (slicks.length() > 0)
            for (uint b = 0; b < blocks.length(); b++)
            {
                Block@ k = blocks[b];
                if (k.fixed || k.slick > 0) continue;
                for (uint s = 0; s < slicks.length(); s++)
                    if (slicks[s].distance(k.body.position) < max(k.w, k.h) * 0.6f + 20)
                    {
                        k.slick = 6;
                        k.body.friction = 0.03f;
                        break;
                    }
            }
        slicks.resize(0);
        for (uint b = 0; b < blocks.length(); b++)
        {
            Block@ k = blocks[b];
            if (k.slick > 0)
            {
                k.slick -= dt;
                if (k.slick <= 0) k.body.friction = Stuffs::friction(k.stuff);
            }
        }
    }

    // A fart blast or a bang: everything near is pushed away and hurt, enemies most; fart clouds make them faint.
    void blast(const Vec2 &in at, float radius, float push, float hurt, bool fart)
    {
        Scene::burst(fart ? "fart" : "splat", at, fart ? 40 : 30);
        Scene::burst("stink", at, 20);
        shake = max(shake, 0.9f);
        Scene::slow(0.08f);
        flash = max(flash, 0.3f);
        swarm.scare(at, radius * 2);
        for (uint i = 0; i < blocks.length(); i++)
        {
            Block@ b = blocks[i];
            if (b.fixed) continue;
            Vec2 d = b.body.position - at;
            float far = d.length();
            if (far > radius + max(b.w, b.h) * 0.5f) continue;
            float strength = 1 - clamp(far / (radius + 1), 0, 1) * 0.7f;
            b.body.push((far > 1 ? d / far : Vec2(0, -1)) * push * strength * min(3.0f, b.body.mass) * 0.12f);
            b.health -= 500 * hurt * strength;
        }
        for (uint i = 0; i < enemies.length(); i++)
        {
            Enemy@ e = enemies[i];
            Vec2 d = e.body.position - at;
            float far = d.length();
            if (far > radius + e.radius) continue;
            float strength = 1 - clamp(far / (radius + 1), 0, 1) * 0.6f;
            if (e.body.mass > 0) e.body.push((far > 1 ? d / far : Vec2(0, -1)) * push * strength * 0.12f);
            hurtEnemy(e, 700 * hurt * strength, at, fart ? 2 : 1);
            if (fart && e.boss && e.foe == Potpourri) { e.cloud = 0; e.cloudBack = 6; popup("CLOUD CLEARED!", e.body.position + Vec2(0, -120), Color(0.7f, 1, 0.3f), 1.2f); }
        }
        // Broken by it: what has no health left goes.
        for (int i = int(blocks.length()) - 1; i >= 0; i--)
            if (!blocks[uint(i)].fixed && blocks[uint(i)].most > 0 && blocks[uint(i)].health <= 0) smash(uint(i), blocks[uint(i)].body.position);
        for (int i = int(enemies.length()) - 1; i >= 0; i--)
            if (enemies[uint(i)].health <= 0) knockOut(uint(i));
    }
}
