import GGFeaturesShared
import ProfileModel

/// «Больше вариантов отключения» (GGExtrasSettings.extraMuteDurations): 4 h, 8 h and 1 day in the
/// profile's mute menu, after the shortest preset. The chat list's and the chat's menus take the
/// same intervals directly (GGExtrasPolicy.mutePresetValues).
enum GGExtrasMuteIntervals {
    static func register() {
        GGProfileModelHooks.muteIntervals.register({ values in
            let extras = GGExtrasPolicy.extraMuteIntervals
            guard !extras.isEmpty, !values.isEmpty else {
                return values
            }
            var result = values
            result.insert(contentsOf: extras, at: 1) // after the shortest preset (1 h)
            return result
        })
    }
}
