// The only file you need to edit to change the language.
// Each layer is rows of keys; each key is the string inserted when tapped.
//
// Base/Shift key placement is frequency-driven, not alphabetical. Method:
//   1. Counted each key's frequency (as exact text, so 2-codepoint keys like
//      "ាំ" are counted as that exact sequence) across ~600 random Khmer
//      Wikipedia articles (~90K characters — a modest sample; treat this as
//      a reasonable starting order, not a precise ranking).
//   2. Gave every key position (row, column) an "ease" score for two-thumb
//      phone typing: the middle row easiest, the top row hardest; within a
//      row, ease falls off from center to edge (thumb reach, not a measured
//      heatmap for this exact device).
//   3. Assigned the 28 most frequent keys to Base (so they're one tap, not
//      two) and the rest to Shift, each sorted onto that layer's positions
//      by ease, alternating left/right on ties so frequency mass stays
//      balanced between the two thumbs rather than piling onto one side.
// Rerun by re-fetching a corpus and feeding it through the same scoring
// pass in the project's history if you want to refresh this later.
//
// Two content fixes made alongside the reorder: the old Shift layer
// repeated "ម" (already on Base, so Shift gave back a letter you already
// had); that slot now holds "់" (U+17CB), a common diacritic the corpus
// scan showed was frequent (rank ~16) but missing from the keyboard
// entirely. The obsolete/unused "ឞ" (frequency 0 in the corpus) is kept
// for completeness but, correctly, lands in the single hardest-to-reach
// slot.
//
// Check this against a native speaker's judgment — corpus frequency alone
// doesn't capture everything (e.g. which letters cluster in common words).

struct Layer {
    let name: String
    let rows: [[String]]
}

enum Layout {
    static let layers: [Layer] = [
        Layer(name: "Base", rows: [
            ["ែ", "វ", "ទ", "យ", "ប", "ក", "ល", "ី", "ដ", "អ"],
            ["គ", "ជ", "ិ", "ង", "្", "ា", "ស", "់", "ព", "ូ"],
            ["េ", "ុ", "ម", "រ", "ន", "ត", "ច", "ើ"],
        ]),
        Layer(name: "Shift", rows: [
            ["៕", "ឌ", "ផ", "ធ", "ៅ", "ហ", "ះ", "ឹ", "ឺ", "ឞ"],
            ["ឈ", "ោះ", "ថ", "ខ", "ោ", "ួ", "ំ", "ភ", "ឡ", "ុំ"],
            ["ឃ", "ៃ", "។", "ាំ", "ណ", "ញ", "ឆ", "ឬ"],
        ]),
        // Reached via the "123" key, like the numbers/symbols pages on
        // Apple's own keyboard. Khmer digits + common punctuation first,
        // since this is a Khmer keyboard; Arabic digits + more symbols are
        // one more tap away (the "#+=" / "123" key swaps between these two).
        Layer(name: "Numbers", rows: [
            ["១", "២", "៣", "៤", "៥", "៦", "៧", "៨", "៩", "០"],
            ["-", "/", ":", ";", "(", ")", "៛", "&", "@", "\""],
            [".", ",", "?", "!", "'", "។", "៕", "៖"],
        ]),
        Layer(name: "Symbols", rows: [
            ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
            ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
            ["_", "\\", "|", "~", "<", ">", "$", "£"],
        ]),
    ]
}
