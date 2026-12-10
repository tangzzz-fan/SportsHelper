import Foundation

public enum PlanGenerator {
    typealias CatalogItem = PlanCatalog.Item

    static let catalog: [CatalogItem] = PlanCatalog.items

    public static func blockedCatalogIds(for injuries: String) -> Set<String> {
        PlanCatalog.blockedIds(for: injuries)
    }

    public static func makePlan(
        profile: UserProfile,
        variation: Int = 0,
        now: Date = Date(),
        language: CoreLanguage = .zhHans
    ) -> WorkoutPlan {
        let blocked = blockedCatalogIds(for: profile.injuries)
        let available = catalog.filter { item in
            !blocked.contains(item.id) && profile.equipment.contains(item.equipment)
        }

        let sets = setsForLevel(profile.level)
        let dose = doseForGoal(profile.goal, level: profile.level)
        let rest = restForGoal(profile.goal)
        let trainingWeekdays = Set(profile.availableWeekdays)
        var rotation = 0

        var days: [PlanDay] = []
        for weekday in Weekday.allCases {
            let dayIndex = weekday.rawValue
            guard trainingWeekdays.contains(weekday) else {
                days.append(PlanDay(
                    dayIndex: dayIndex,
                    weekday: weekday,
                    isRestDay: true,
                    title: language.pick(zh: "休息", en: "Rest"),
                    scheduledTime: nil,
                    estimatedMinutes: 0,
                    blocks: []
                ))
                continue
            }

            let focus = focusFor(rotation: rotation + variation * 2)
            rotation += 1
            days.append(makeTrainingDay(
                weekday: weekday,
                focus: focus,
                pool: available,
                sets: sets,
                dose: dose,
                rest: rest,
                profile: profile,
                variation: variation * (dayIndex + 1),
                language: language
            ))
        }

        return WorkoutPlan(
            meta: PlanMeta(
                title: "\(profile.goal.name(in: language)) · \(profile.level.name(in: language))",
                goal: profile.goal,
                level: profile.level,
                daysPerWeek: trainingWeekdays.count,
                sessionMinutes: profile.sessionMinutes
            ),
            days: days,
            source: .generated,
            createdAt: now
        )
    }

    static let maxMainItems = 5
    static let maxMainSets = 6
    static let maxItemsPerLeadMuscle = 2
    static let minSpecializedItems = 3
    static let minSlotsPerGroup = 2

    private static func spread(
        _ candidates: [CatalogItem],
        limit: Int,
        seeded: [CatalogItem] = []
    ) -> [CatalogItem] {
        var counts: [Muscle: Int] = [:]
        var picked: [CatalogItem] = seeded
        for item in seeded {
            guard let lead = leadMuscle(of: item.id) else { continue }
            counts[lead, default: 0] += 1
        }
        for pass in 1...maxItemsPerLeadMuscle {
            for item in candidates {
                guard picked.count < limit else { return picked }
                guard picked.contains(where: { $0.id == item.id }) == false else { continue }
                guard let lead = leadMuscle(of: item.id) else {
                    if pass == 1 { picked.append(item) }
                    continue
                }
                guard (counts[lead] ?? 0) < pass else { continue }
                counts[lead, default: 0] += 1
                picked.append(item)
            }
        }
        return picked
    }

    static func leadSets(of day: PlanDay) -> [Muscle: Int] {
        var out: [Muscle: Int] = [:]
        for item in day.blocks.filter({ $0.kind != .warmup }).flatMap(\.items) {
            guard let lead = leadMuscle(of: item.catalogId) else { continue }
            out[lead, default: 0] += item.sets
        }
        return out
    }

    static func leadMuscle(of catalogId: String) -> Muscle? {
        let muscles = PrimaryMuscleMap.muscles(for: catalogId)
        return Muscle.allCases.first(where: muscles.contains)
    }

    private enum Focus {
        case lower, upper, full

        var joint: PlanCatalog.Item.Joint? {
            switch self {
            case .lower: .lower
            case .upper: .upper
            case .full: nil
            }
        }

        func claims(_ item: CatalogItem) -> Bool {
            guard let joint else { return true }
            return item.joint == joint
        }

        var needsEveryGroup: Bool {
            switch self {
            case .full: true
            case .lower, .upper: false
            }
        }
    }

    private static func groupSeeds(in pool: [CatalogItem], shift: Int) -> [CatalogItem] {
        let lower = spread(rotated(pool.filter { $0.joint == .lower }, by: shift), limit: minSlotsPerGroup)
        let upper = spread(rotated(pool.filter { $0.joint == .upper }, by: shift), limit: minSlotsPerGroup)
        var seeds: [CatalogItem] = []
        for index in 0..<max(lower.count, upper.count) {
            if index < lower.count { seeds.append(lower[index]) }
            if index < upper.count { seeds.append(upper[index]) }
        }
        return seeds
    }

    private static func resolvedFocus(_ focus: Focus, candidates: [CatalogItem]) -> Focus {
        guard let joint = focus.joint else { return .full }
        let own = candidates.filter { $0.joint == joint }
        return spread(own, limit: maxMainItems).count >= minSpecializedItems ? focus : .full
    }

    private static func focusFor(rotation: Int) -> Focus {
        switch rotation % 3 {
        case 0: .lower
        case 1: .upper
        default: .full
        }
    }


    private static func setsForLevel(_ level: TrainingLevel) -> Int {
        switch level {
        case .beginner: 2
        case .intermediate: 3
        case .advanced: 4
        }
    }

    private static func restForGoal(_ goal: PlanGoal) -> Int {
        switch goal {
        case .loseFat: 45
        case .buildMuscle: 90
        case .endurance: 40
        case .generalFitness: 60
        case .mobility: 45
        }
    }

    private static func doseForGoal(_ goal: PlanGoal, level: TrainingLevel) -> SetTarget {
        let reps: Int
        switch goal {
        case .loseFat: reps = 15
        case .buildMuscle: reps = 10
        case .endurance: reps = 18
        case .generalFitness: reps = 12
        case .mobility: reps = 12
        }
        let adjusted = level == .beginner ? max(6, reps - 3) : reps
        return SetTarget(type: .reps, value: adjusted, perSide: false)
    }

    private static func rotated(_ items: [CatalogItem], by offset: Int) -> [CatalogItem] {
        guard items.count > 1, offset != 0 else { return items }
        let shift = ((offset % items.count) + items.count) % items.count
        return Array(items[shift...] + items[..<shift])
    }

    private static func staticSeconds(for level: TrainingLevel) -> Int {        switch level {
        case .beginner: 30
        case .intermediate: 40
        case .advanced: 50
        }
    }

    private static func makeTrainingDay(
        weekday: Weekday,
        focus: Focus,
        pool: [CatalogItem],
        sets: Int,
        dose: SetTarget,
        rest: Int,
        profile: UserProfile,
        variation: Int = 0,
        language: CoreLanguage = .zhHans
    ) -> PlanDay {
        let warmup = pool.filter(\.isDynamic).first
        let mainCandidates = pool.filter { $0.joint != .core && !$0.isDynamic }
        let shift = variation + weekday.rawValue
        let coreCandidates = rotated(pool.filter { $0.joint == .core }, by: shift)

        let dayFocus = resolvedFocus(focus, candidates: mainCandidates)
        let mainPool = rotated(mainCandidates.filter { dayFocus.claims($0) }, by: shift)

        let targetSeconds = profile.sessionMinutes * 60
        let workPerSet = dose.estimatedWorkSeconds
        let warmupCost = (warmup != nil) ? 40 + 20 : 0
        let coreItem = coreCandidates.first
        let coreSets = max(1, sets - 1)
        let coreCost = coreItem == nil ? 0 : coreSets * (staticSeconds(for: profile.level) + 30)
        let budget = max(0, targetSeconds - warmupCost - coreCost)

        let usable = Int(Double(budget) * 0.85)
        let perSet = max(1, workPerSet + rest)

        let seeds = dayFocus.needsEveryGroup ? groupSeeds(in: mainPool, shift: shift) : []
        let picked = spread(mainPool, limit: maxMainItems, seeded: seeds)
        var mainCount = max(1, picked.count)
        var mainSets = max(1, sets)
        let floor = min(2, picked.count)
        while mainCount > floor && mainCount * mainSets * perSet > usable {
            mainCount -= 1
        }
        while mainSets < maxMainSets && (mainSets + 1) * mainCount * perSet <= usable {
            mainSets += 1
        }
        let main = Array(picked.prefix(mainCount))

        var blocks: [ExerciseBlock] = []

        if let warmup {
            blocks.append(ExerciseBlock(
                blockId: "\(weekday.rawValue)-warmup",
                kind: .warmup,
                title: language.pick(zh: "热身", en: "Warm-up"),
                rounds: 1,
                restBetweenItemsSec: 20,
                restBetweenRoundsSec: 0,
                items: [
                    ExercisePrescription(
                        itemId: "\(weekday.rawValue)-warmup-1",
                        catalogId: warmup.id,
                        name: localizedName(warmup.id, fallback: warmup.name, language: language),
                        sets: 1,
                        target: SetTarget(type: .durationSec, value: 40, perSide: false),
                        restSec: 20,
                        tempo: "",
                        load: Load(type: .bodyweight, value: 0)
                    )
                ]
            ))
        }

        blocks.append(ExerciseBlock(
            blockId: "\(weekday.rawValue)-main",
            kind: .main,
            title: title(for: dayFocus, language: language),
            rounds: 1,
            restBetweenItemsSec: rest,
            restBetweenRoundsSec: 0,
            items: main.enumerated().map { offset, item in
                ExercisePrescription(
                    itemId: "\(weekday.rawValue)-main-\(offset + 1)",
                    catalogId: item.id,
                    name: localizedName(item.id, fallback: item.name, language: language),
                    sets: mainSets,
                    target: item.isStatic
                        ? SetTarget(type: .durationSec, value: staticSeconds(for: profile.level), perSide: false)
                        : dose,
                    restSec: rest,
                    tempo: item.isStatic ? "" : "2-0-2",
                    load: Load(type: item.equipment == .dumbbell ? .dumbbell : .bodyweight, value: 0)
                )
            }
        ))

        if let core = coreItem {
            blocks.append(ExerciseBlock(
                blockId: "\(weekday.rawValue)-core",
                kind: .cooldown,
                title: language.pick(zh: "核心收尾", en: "Core finisher"),
                rounds: 1,
                restBetweenItemsSec: 30,
                restBetweenRoundsSec: 0,
                items: [
                    ExercisePrescription(
                        itemId: "\(weekday.rawValue)-core-1",
                        catalogId: core.id,
                        name: localizedName(core.id, fallback: core.name, language: language),
                        sets: max(1, sets - 1),
                        target: core.isStatic
                            ? SetTarget(type: .durationSec, value: staticSeconds(for: profile.level), perSide: false)
                            : dose,
                        restSec: 30,
                        tempo: "",
                        load: Load(type: .bodyweight, value: 0)
                    )
                ]
            ))
        }

        let minutes = estimatedMinutes(blocks: blocks)
        return PlanDay(
            dayIndex: weekday.rawValue,
            weekday: weekday,
            isRestDay: false,
            title: title(for: dayFocus, language: language),
            scheduledTime: TimeOfDay(
                hour: profile.reminderTime.hour,
                minute: profile.reminderTime.minute
            ),
            estimatedMinutes: minutes,
            blocks: blocks
        )
    }

    private static func title(for focus: Focus, language: CoreLanguage) -> String {
        switch focus {
        case .lower: language.pick(zh: "下肢力量", en: "Lower body strength")
        case .upper: language.pick(zh: "上肢与核心", en: "Upper body & core")
        case .full: language.pick(zh: "全身循环", en: "Full body circuit")
        }
    }

    private static func localizedName(_ id: String, fallback: String, language: CoreLanguage) -> String {
        ExerciseLibrary.entry(for: id)?.name(in: language) ?? fallback
    }

    private static func estimatedMinutes(blocks: [ExerciseBlock]) -> Int {
        var seconds = 0
        for block in blocks {
            for item in block.items {
                let workPerSet = item.target.estimatedWorkSeconds
                seconds += item.sets * (workPerSet + item.restSec)
            }
        }
        return max(10, Int((Double(seconds) / 60).rounded()))
    }
}
