import Foundation

extension ExerciseCatalogEN {
    static let lowerTable: [String: ExerciseTextEN] = [
        "squat": .init(
            "Squat",
            [
                "Feet shoulder-width apart, toes turned slightly out",
                "Sit your hips back first, knees tracking over your toes",
                "Go down until the thighs are about parallel, then stand up"
            ],
            ["Knees caving inward", "Heels lifting as the weight shifts to the balls of your feet"],
            regression: "Wall sit"
        ),
        "lunge": .init(
            "Lunge",
            [
                "Split the feet about one long step apart",
                "As you lower, keep the front knee roughly over the foot",
                "Stay upright — don't lean the torso forward"
            ],
            ["Step too short, so the knee drops toward the floor", "Swaying side to side"],
            regression: "Bodyweight squat"
        ),
        "glute_bridge": .init(
            "Glute bridge",
            [
                "Lie on your back, knees bent, heels close to the glutes",
                "Squeeze the glutes before you lift, not the low back",
                "Pause one second at the top before lowering"
            ],
            ["Arching the low back", "Pushing up from the back instead of the glutes"],
            regression: "Half-range glute bridge"
        ),
        "hip_thrust": .init(
            "Hip thrust",
            [
                "Rest the shoulder blades on a couch or bed edge, feet hip-width",
                "Squeeze the glutes until hips, torso and shoulders line up",
                "Pause at the top with the chin tucked; a dumbbell across the hips adds load"
            ],
            ["Arching the back instead of extending the hips", "Feet too far forward, so the hamstrings take over"],
            regression: "Half-range hip thrust"
        ),
        "single_leg_glute_bridge": .init(
            "Single-leg glute bridge",
            [
                "Lie on your back with one foot planted, the other leg straight and lifted",
                "Drive through the planted foot and keep the pelvis level",
                "Lower under control — don't drop the hips"
            ],
            ["One side of the pelvis dropping", "Borrowing momentum by flexing the lifted foot"],
            regression: "Two-leg glute bridge"
        ),
        "clamshell": .init(
            "Clamshell",
            [
                "Lie on your side with the knees bent about 90°, heels together, hips stacked",
                "Keep the heels touching and rotate the top knee open",
                "Pause at the top, then close slowly; bodyweight alone works"
            ],
            ["Rolling the pelvis backward", "Twisting the waist instead of rotating the hip"],
            regression: "Small-range clamshell"
        ),
        "side_lying_leg_raise": .init(
            "Side-lying leg raise",
            [
                "Lie on your side, bottom leg slightly bent, top leg straight",
                "Toes facing forward, lift the leg to about 45°",
                "Control the way down — don't let it touch the bottom leg"
            ],
            ["Swinging the leg forward", "Pelvis rolling back so you end up half on your back"],
            regression: "Bent-knee side-lying raise"
        ),
        "wall_sit": .init(
            "Wall sit",
            [
                "Back against the wall, feet about a foot and a half out",
                "Thighs near parallel, knees stacked over the ankles",
                "Breathe steadily — don't hold your breath"
            ],
            ["Knees drifting past the toes", "Hands pressing on the thighs for support"],
            regression: "Shallow wall sit"
        ),
        "calf_raise": .init(
            "Calf raise",
            [
                "Balls of the feet planted, heels rising as high as they go",
                "Pause one second at the top, then lower slowly",
                "A wall or chair for balance is fine"
            ],
            ["Bouncing for momentum", "Dropping fast with no control on the way down"],
            regression: "Two-leg calf raise at the wall"
        ),
        "jumping_jack": .init(
            "Jumping jack",
            [
                "Jump the feet wide and take the arms overhead",
                "Land with soft knees, balls of the feet first",
                "Keep a steady rhythm"
            ],
            ["Landing on straight legs", "Arms only reaching shoulder height"],
            regression: "Step-out jack"
        ),
        "high_knees": .init(
            "High knees",
            [
                "Drive the thighs up to about parallel",
                "Land on the balls of the feet at a steady cadence",
                "Keep the torso upright"
            ],
            ["Leaning back", "Slamming the feet into the floor"],
            regression: "Marching in place"
        ),
        "march_in_place": .init(
            "Marching in place",
            [
                "Stand tall and lift the knees alternately to hip height",
                "Let the arms swing naturally and breathe evenly",
                "Land softly, balls of the feet first"
            ],
            ["Knees so high the low back takes over", "Stomping on landing"],
            regression: "Marching in place at the wall"
        ),
        "hip_circle": .init(
            "Hip circle",
            [
                "Hands on the hips, feet slightly wider than the shoulders",
                "Draw big circles with the pelvis, 10 in each direction",
                "Only the pelvis moves — the upper body stays still"
            ],
            ["Twisting the waist instead of circling the hip", "Knees caving inward"],
            regression: "Small pelvic tilt"
        ),
        "ankle_circle": .init(
            "Ankle circle",
            [
                "Point one foot and draw circles with the toes",
                "10 circles in each direction",
                "Start small and widen the range"
            ],
            ["The whole leg turning with the ankle", "Circling too fast"],
            regression: "Ankle pump"
        ),
        "quad_stretch": .init(
            "Quad stretch",
            [
                "One hand on the wall, the other holding the same-side ankle",
                "Pull the heel toward the glutes with the knee pointing down",
                "Push the hips forward to feel the front of the thigh"
            ],
            ["Letting the knee flare out", "Arching the low back to compensate"],
            regression: "Side-lying quad stretch"
        ),
        "hamstring_stretch": .init(
            "Hamstring stretch",
            [
                "Rest one foot on a low step or chair, leg straight",
                "Hinge from the hip and bring the chest toward the leg",
                "Keep the back flat — don't round it"
            ],
            ["Rounding the back to reach the toes", "Locking the knee into hyperextension"],
            regression: "Lying single-leg stretch"
        ),
        "hip_flexor_stretch": .init(
            "Hip flexor stretch",
            [
                "Kneel on one knee into a lunge position",
                "Tuck the pelvis and push the hips forward",
                "Feel the front of the trailing hip lengthen"
            ],
            ["Arching the back instead of pushing the hips", "Front knee far past the toes"],
            regression: "Standing hip flexor stretch at the wall"
        ),
        "calf_stretch": .init(
            "Calf stretch",
            [
                "Face a wall with both hands on it",
                "Back leg straight, heel pressing into the floor",
                "Lean forward to feel the back of the calf"
            ],
            ["Back heel lifting", "Toes turned out"],
            regression: "Seated towel stretch"
        ),
        "butterfly": .init(
            "Butterfly",
            [
                "Sit with the soles of the feet together and the knees opening out",
                "Hold the feet and lengthen the spine upward",
                "Hinge from the hip and keep the back long"
            ],
            ["Pressing the knees down with your hands", "Rounding the back to reach the feet"],
            regression: "Single-leg hip opener"
        ),
        "dumbbell_rdl": .init(
            "Dumbbell Romanian deadlift",
            [
                "Stand tall with the dumbbells in front of the thighs",
                "Push the hips back with the knees slightly bent",
                "Lower to mid-shin and feel the hamstrings stretch"
            ],
            ["Rounding the back on the way down", "Bending over instead of hinging at the hip"],
            regression: "Bodyweight hip hinge"
        ),
        "single_leg_rdl": .init(
            "Single-leg Romanian deadlift",
            [
                "Stand on one leg, the other toe lightly touching the floor",
                "Push the hips back as the torso tips forward",
                "Hamstrings lengthen on the way down, glutes squeeze on the way up",
                "Shown with a dumbbell — bodyweight works the same way"
            ],
            ["Rounding the back and nodding toward the floor", "Locking the standing knee"],
            regression: "Bodyweight hip hinge"
        ),
        "single_leg_calf_raise": .init(
            "Single-leg calf raise",
            [
                "Ball of one foot planted, the other hooked behind the ankle",
                "Steady yourself first, then rise as high as you can",
                "Pause at the top; keep the heel off the floor on the way down"
            ],
            ["Leaning on the wall to help", "Lowering too fast with no control"],
            regression: "Two-leg calf raise"
        ),
        "single_leg_stand": .init(
            "Single-leg stand",
            [
                "Stand tall on one foot with the other lifted clear",
                "Keep the pelvis level — don't drop the lifted side",
                "Fix your eyes on one point, hold 30 seconds, then switch"
            ],
            ["Pelvis dropping and the body leaning over the standing leg", "Standing knee bending or the inner foot lifting"],
            regression: "Single-leg stand at the wall"
        ),
        "seated_leg_raise": .init(
            "Seated leg raise",
            [
                "Sit on a chair, back tall, hands holding the seat",
                "Straighten one leg to parallel with the floor, toes pulled up",
                "Pause a second, then lower slowly — no dropping"
            ],
            ["Leaning the torso back for momentum", "The lifted leg staying bent"],
            regression: "Seated knee extension"
        ),
        "straight_leg_raise": .init(
            "Straight leg raise",
            [
                "Lie on your back, both legs straight, low back pressed down",
                "Lift one straight leg to 45° with the toes pointing up",
                "Slow up, slow down — the heel doesn't touch between reps"
            ],
            ["Low back arching off the floor", "The other knee bending to help"],
            regression: "Bent-knee leg raise"
        ),
        "stair_climb": .init(
            "Stair climb",
            [
                "Put the whole foot on the step, knee tracking over the toes",
                "Drive up with the leg that is on the step",
                "Stay upright — don't fold forward"
            ],
            ["Only the ball of the foot on the step", "Leaning so far forward it turns into a crawl"],
            regression: "Single-step step-up"
        )
    ]
}
