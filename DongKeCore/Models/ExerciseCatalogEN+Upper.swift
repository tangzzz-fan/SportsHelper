import Foundation

extension ExerciseCatalogEN {
    static let upperTable: [String: ExerciseTextEN] = [
        "push_up": .init(
            "Push-up",
            [
                "Hands a little wider than the shoulders, elbows about 45°",
                "Body in one line from shoulders to ankles",
                "Lower until the chest is close to the floor, then press up"
            ],
            ["Hips sagging or piked up", "Elbows flaring straight out to 90°"],
            regression: "Knee push-up"
        ),
        "dumbbell_row": .init(
            "Dumbbell row",
            [
                "Hinge at the hips and keep the back flat",
                "Pull the dumbbell close to the body toward the hip",
                "Set the shoulder blade back first, then drive the arm"
            ],
            ["Swinging the weight up from the low back", "Shrugging so the traps take over"],
            regression: "Band row"
        ),
        "shoulder_press": .init(
            "Shoulder press",
            [
                "Dumbbells at shoulder height, palms facing forward",
                "Press up without shrugging",
                "Lower only to ear height"
            ],
            ["Leaning back to help the press", "Locking the elbows hard at the top"],
            regression: "Bodyweight press"
        ),
        "superman": .init(
            "Superman",
            [
                "Lie face down with the arms reaching forward",
                "Lift the opposite arm and leg at the same time",
                "Exhale as you lift, inhale as you lower"
            ],
            ["Lifting too high and overextending the low back", "Holding your breath"],
            regression: "Alternating limb lift"
        ),
        "arm_circle": .init(
            "Arm circle",
            [
                "Feet shoulder-width apart, arms out to the sides",
                "Small circles growing bigger, 15 seconds each direction",
                "Keep the shoulders relaxed — no shrugging"
            ],
            ["Circling too fast and flinging the arms", "Only the wrists moving while the shoulders stay frozen"],
            regression: "Single-arm alternating circles"
        ),
        "scapular_circle": .init(
            "Scapular circle",
            [
                "Arms hanging naturally at the sides",
                "Roll the shoulder blades back, up, forward and down",
                "Move slowly and feel the blades glide on the ribcage"
            ],
            ["Shrugging instead of moving the shoulder blade", "Rushing it into a shoulder fling"],
            regression: "Scapular retraction hold"
        ),
        "chest_stretch": .init(
            "Chest stretch",
            [
                "Forearm on a door frame, elbow slightly above the shoulder",
                "Lean the body forward and draw the shoulder blade back",
                "Feel the chest lengthen and keep breathing"
            ],
            ["Elbow too low, so it stretches the front of the shoulder instead", "Shrugging"],
            regression: "Single-hand wall twist"
        ),
        "neck_stretch": .init(
            "Neck stretch",
            [
                "Sit tall and rest the right hand on the left side of the head",
                "Tilt the head to the right while the left shoulder drops",
                "Stop at the first stretch and switch after 20 seconds"
            ],
            ["Pressing down hard with the hand", "Letting the shoulder shrug up with the tilt"],
            regression: "Chin tuck hold"
        ),
        "thread_needle": .init(
            "Thread the needle",
            [
                "From all fours, slide the right arm under the left",
                "Rest the right shoulder and ear on the floor",
                "Hold 20 seconds, then switch sides"
            ],
            ["Pushing the head down instead of rotating the ribcage", "Locking the supporting elbow"],
            regression: "Kneeling thoracic rotation"
        ),
        "dumbbell_bench_press": .init(
            "Dumbbell bench press",
            [
                "Lie on a flat or 30° bench with the dumbbells beside the chest",
                "Draw the shoulder blades back and down, elbows about 45°",
                "Press until the arms are almost straight — don't lock out"
            ],
            ["Shrugging while pressing", "Flaring the elbows fully out to 90°"],
            regression: "Dumbbell floor press"
        ),
        "dumbbell_floor_press": .init(
            "Dumbbell floor press",
            [
                "Lie on the floor with the knees bent and feet planted",
                "Lower the dumbbells until the upper arms touch the floor",
                "Keep the wrists neutral as you press up"
            ],
            ["Slamming the elbows into the floor", "Arching the low back off the floor"],
            regression: "Single-arm floor press"
        ),
        "lateral_raise": .init(
            "Lateral raise",
            [
                "Stand with the dumbbells at the sides",
                "Slight elbow bend, raise out to the side to shoulder height",
                "Pinkies a touch higher than the thumbs"
            ],
            ["Shrugging to lift the weight", "Swinging up with momentum"],
            regression: "Band lateral raise"
        ),
        "biceps_curl": .init(
            "Biceps curl",
            [
                "Stand tall with the palms facing forward",
                "Keep the elbows pinned to the sides and curl the forearms up",
                "Pause at the top, then lower slowly"
            ],
            ["Elbows drifting forward and back", "Rocking the torso to help"],
            regression: "Band curl"
        ),
        "chin_tuck": .init(
            "Chin tuck",
            [
                "Sit tall or stand against a wall, eyes level",
                "Slide the chin straight back as if making a double chin",
                "Hold 5 seconds, then relax — don't look down"
            ],
            ["Dropping the head instead of sliding it back", "Pushing so hard the front of the neck tightens"],
            regression: "Chin tuck lying down"
        ),
        "scapular_retraction": .init(
            "Scapular retraction",
            [
                "Sit or stand tall with the arms down",
                "Draw both shoulder blades back and down",
                "Hold 5 seconds without shrugging"
            ],
            ["Shrugging instead of retracting", "Arching the back to push the chest out"],
            regression: "Short-range retraction"
        ),
        "wall_slide": .init(
            "Wall slide",
            [
                "Stand with the back of the head, upper back and glutes on the wall",
                "Arms in a W against the wall, slide them slowly overhead",
                "Stop at your limit, then return slowly to the W"
            ],
            ["Low back arching away from the wall", "Arms peeling off the wall for help"],
            regression: "Short-range wall slide"
        ),
        "neck_isometric": .init(
            "Neck isometric",
            [
                "Sit tall and place a palm against the forehead",
                "Press head and hand together without moving the neck; hold 5 seconds",
                "Do it in all four directions, once each"
            ],
            ["The head actually moving", "Holding your breath while pressing"],
            regression: "Light-pressure neck isometric"
        ),
        "bench_dip": .init(
            "Bench dip",
            [
                "Sit with the back to a bench and the hands on the edge",
                "Bend the elbows back and lower the body close to the bench",
                "Go down to about 90° and press back up"
            ],
            ["Shoulders creeping up toward the ears", "Sinking so deep it pinches the front of the shoulder"],
            regression: "Straight-arm support"
        ),
        "banded_external_rotation": .init(
            "Banded external rotation",
            [
                "Anchor the band at elbow height beside you",
                "Pin the upper arm to the side with the elbow bent 90°",
                "Only the forearm rotates out — the hand ends further from the body than the elbow"
            ],
            ["The whole arm abducting into a lateral raise", "Upper arm leaving the side so the torso rotates instead"],
            regression: "Bodyweight external rotation"
        ),
        "thoracic_extension": .init(
            "Thoracic extension",
            [
                "Lie on your back with a foam roller across the shoulder blades",
                "Support the head with both hands and extend only the upper back",
                "Keep the pelvis on the floor and inhale as you open"
            ],
            ["Arching the low back along with it", "Hips lifting so the low back does the work"],
            regression: "Lying thoracic extension without the roller"
        ),
        "pendulum": .init(
            "Pendulum",
            [
                "Hinge forward about 70° with the healthy hand on a table",
                "Let the sore arm hang completely loose and draw small circles",
                "Let the body carry the arm — don't lift from the shoulder"
            ],
            ["Actively raising the arm into a lateral raise", "Standing upright, so the arm can't swing"],
            regression: "Passive arm circles"
        )
    ]
}
