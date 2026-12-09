import Foundation

extension ExerciseCatalogEN {
    static let coreTable: [String: ExerciseTextEN] = [
        "bird_dog": .init(
            "Bird dog",
            [
                "Start on all fours with the wrists under the shoulders",
                "Reach the opposite arm and leg out, pelvis level",
                "Hold two seconds, then switch sides"
            ],
            ["Pelvis rotating with the leg", "Looking up or down at the floor"],
            regression: "Leg-only or arm-only reach"
        ),
        "dead_bug": .init(
            "Dead bug",
            [
                "Lie on your back, low back down, arms and knees up",
                "Lower the opposite arm and leg slowly",
                "The low back never leaves the floor"
            ],
            ["Low back arching up", "Moving too fast and relying on momentum"],
            regression: "Single-leg lower"
        ),
        "crunch": .init(
            "Crunch",
            [
                "Lie on your back with the knees bent and the chin slightly tucked",
                "Curl the shoulder blades off the floor with the abs",
                "Exhale as you curl up, inhale as you lower"
            ],
            ["Pulling the neck with your hands", "Flinging the torso up with momentum"],
            regression: "Half-range crunch"
        ),
        "russian_twist": .init(
            "Russian twist",
            [
                "Sit with the knees bent and the torso leaning back slightly",
                "Rotate through the ribcage — the shoulders turn, not just the hands",
                "Keep the feet off the floor or lightly touching"
            ],
            ["Only swinging the arms without turning the torso", "Rounding the back and collapsing the chest"],
            regression: "Russian twist with feet down"
        ),
        "plank": .init(
            "Plank",
            [
                "Elbows directly under the shoulders, forearms on the floor",
                "Squeeze the glutes and the abs together",
                "Head, shoulders, hips and ankles in one line"
            ],
            ["Hips sagging or piked up", "Looking up at the wall"],
            regression: "Knee plank"
        ),
        "side_plank": .init(
            "Side plank",
            [
                "Elbow under the shoulder, body supported on one side",
                "Drive the hips up and keep them there",
                "Hold the same time on both sides"
            ],
            ["Hips sinking toward the floor", "Shoulder creeping up toward the ear"],
            regression: "Knee side plank"
        ),
        "mountain_climber": .init(
            "Mountain climber",
            [
                "Start in a push-up position with the hands on the floor",
                "Alternate driving the knees toward the chest",
                "Keep the shoulders stacked over the wrists"
            ],
            ["Hips piked up or sagging", "Legs moving with no trunk control"],
            regression: "Slow mountain climber"
        ),
        "cat_cow": .init(
            "Cat-cow",
            [
                "Start on all fours, hands under the shoulders, knees under the hips",
                "Inhale and arch, exhale and round — the head follows",
                "Let the spine move segment by segment"
            ],
            ["Moving only the low back, not the ribcage", "Locking the elbows"],
            regression: "Seated spinal rock"
        ),
        "back_stretch": .init(
            "Back stretch",
            [
                "Lie on your back, curl up and hug the knees",
                "Chin slightly tucked, back pressed to the floor",
                "Keep breathing evenly"
            ],
            ["Straining the head up", "Hugging so tight the neck tightens"],
            regression: "Single-knee hug"
        ),
        "child_pose": .init(
            "Child's pose",
            [
                "Kneel and sit the hips back toward the heels",
                "Reach the arms forward and rest the forehead down",
                "Breathe into the back and hold 30 seconds"
            ],
            ["Forcing the kneel when the knees hurt", "Shoulders shrugged up"],
            regression: "Seated forward fold"
        ),
        "med_ball_slam": .init(
            "Med ball slam",
            [
                "Raise the ball overhead and lengthen the whole body",
                "Hinge the hips and knees and slam the ball down in front of the toes",
                "Squat down to pick it up — don't bend over"
            ],
            ["Only the arms working, the trunk left out", "Ball landing between the feet where it can hit the toes"],
            regression: "Bodyweight chop"
        )
    ]
}
