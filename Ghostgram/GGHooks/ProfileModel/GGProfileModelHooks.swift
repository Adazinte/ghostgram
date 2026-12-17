// Compiled into ProfileModel (filegroup //Ghostgram/GGHooks:ProfileModelHookSources). The profile's
// «Отключить на…» submenu (`profileMuteMenu`): extra intervals among the presets. Lives here because
// ProfileModel is pure and sits below the UI library GGHooks; GGExtras registers the intervals at
// launch (GGExtrasPolicy.extraMuteIntervals). The chat list's and the chat's own menus take them
// directly (GGExtrasPolicy.mutePresetValues).

import GGCore

public enum GGProfileModelHooks {
    /// Transformer of the mute menu's intervals, in display order. Values must stay unique. Main thread.
    public static let muteIntervals = GGHookPoint<([Int32]) -> [Int32]>("profileModel.muteIntervals")

    /// The submenu's intervals; `values` unchanged while the point is empty (upstream).
    public static func transformMuteIntervals(_ values: [Int32]) -> [Int32] {
        if GGProfileModelHooks.muteIntervals.isEmpty {
            return values
        }
        var result = values
        for handler in GGProfileModelHooks.muteIntervals.handlers {
            result = handler(result)
        }
        var seen = Set<Int32>()
        return result.filter { seen.insert($0).inserted }
    }
}
