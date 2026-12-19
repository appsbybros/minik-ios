enum LanguageChoiceRewardMapper {
    static func rewardEvent(for event: ActivityEvent) -> RewardEvent? {
        // Rhymes, Opposites and Odd One Out are scored as the page they are built on (WriteScreen).
        let routes = Set<String>([
            "language.firstLetterChoices", "language.firstLetterPictures",
            "language.imageToWord", "language.wordToImage", "language.mixed"
        ]).union(PictureGameProgressReporting.activityIDs)
        let skills = Set<SkillID>([
            LanguageSkillIDs.initialLetterAssociation, LanguageSkillIDs.wordImageAssociation,
            LanguageSkillIDs.wordRecognition
        ]).union(PictureGameProgressReporting.skills)
        guard event.kind == .gradedAttempt,
              event.context.product == .minikPlus || event.context.product == .minikPlusEnglish,
              routes.contains(event.context.activityID.rawValue),
              let attempt = event.attemptData,
              (attempt.activityFamily == .multipleChoice ||
               (event.context.activityID.rawValue == "language.mixed" && attempt.activityFamily == .mixed)),
              let skill = attempt.skillID, skills.contains(skill),
              attempt.mathLevelID == nil else { return nil }
        let reason: RewardReason
        switch attempt.result {
        case .correct: reason = .correctAnswer
        case .incorrect: reason = .incorrectAnswer
        case .skipped: return nil
        }
        return RewardEvent(
            id: event.id, sourceActivityEventID: event.id,
            scope: RewardScope(ownerID: .localDefault, product: event.context.product),
            reason: reason, occurredAt: event.occurredAt
        )
    }
}
