// The only file you need to edit to change the language.
// Each layer is rows of keys; each key is the string inserted when tapped.
//
// Layer structure (Base/Shift/Numbers/Symbols) matches the touch layout of
// Keyman's "Khmer Angkor" keyboard — Default/Shift/Khmer-Numeric/Arabic-
// Numeric — a well-established reference for Khmer input method design, not
// something invented for this project.
//
// Base/Shift key placement is frequency-driven, not alphabetical. Method:
//   1. Counted each key's frequency (as exact text, so 2-codepoint keys like
//      "ាំ" are counted as that exact sequence) across ~600 random Khmer
//      Wikipedia articles (~90K characters — a modest sample; treat this as
//      a reasonable starting order, not a precise ranking).
//   2. Gave every key position (row, column) an "ease" score for two-thumb
//      phone typing: inner rows easier than the extra top row added for
//      overflow, and within a row, ease falls off from center to edge
//      (thumb reach, not a measured heatmap for this exact device).
//   3. Assigned the 32 most frequent keys to Base (one tap, not two) and
//      the rest to Shift, each sorted onto that layer's positions by ease,
//      alternating left/right on ties so frequency mass stays balanced
//      between the two thumbs.
//
// The character set itself was verified against the Khmer Unicode block
// (33 standard consonants + dependent vowels/signs) and cross-checked
// against Keyman's Khmer Angkor documentation, which classifies characters
// into mainstream vs. "discouraged/obsolete" vs. "used in minority
// languages" — not left to guesswork. Three fixes came out of that pass:
//   - The old Shift layer repeated "ម" (already on Base, so Shift gave back
//     a letter you already had).
//   - "ឞ" (SSO) was dropped: Keyman itself files it under minority-language
//     characters, not mainstream Khmer, matching its 0 corpus occurrences.
//   - "ឋ" (TTHA) and "ឍ" (TTHO) were added — real standard consonants
//     (paired with ដ/ឌ as the retroflex series in Keyman's own layout) that
//     were missing entirely — along with 9 vowel signs/diacritics (ៀ ៉ ៊ ័
//     ៏ ៍ ៈ ឿ ៌) the corpus scan showed were genuinely common but absent.
//     Keyman's docs put diacritics on the Shift layer, which is where these
//     landed here too.
// Independent vowels (ឱ ឥ ឯ ឧ etc.) went to the Numbers layer instead of
// Base/Shift, following Keyman's own precedent: "almost all independent
// vowels are grouped together" on its Khmer-Numeric page.
//
// Check this against a native speaker's judgment — corpus frequency and a
// second keyboard's conventions narrow the guesswork, but don't replace it.

struct Layer {
    let name: String
    let rows: [[String]]
}

enum Layout {
    static let layers: [Layer] = [
        Layer(name: "Base", rows: [
            ["ណ", "ច", "ទ", "ាំ"],
            ["ោ", "ូ", "ី", "យ", "ប", "ក", "ល", "ុ", "គ", "ួ"],
            ["េ", "វ", "ិ", "ង", "្", "ា", "ស", "់", "ដ", "ើ"],
            ["ែ", "ជ", "ម", "រ", "ន", "ត", "ព", "អ"],
        ]),
        Layer(name: "Shift", rows: [
            ["ឬ", "ោះ", "ៃ", "ឍ"],
            ["ឿ", "៍", "ឡ", "៉", "ញ", "ះ", "ផ", "៊", "ឌ", "៌"],
            ["ឈ", "ឋ", "ឹ", "ថ", "ៅ", "ហ", "ធ", "ឆ", "៏", "ុំ"],
            ["ៈ", "ឺ", "ភ", "ខ", "ំ", "ៀ", "័", "ឃ"],
        ]),
        // Reached via the "123" key, like the numbers/symbols pages on
        // Apple's own keyboard. Khmer digits + common punctuation first,
        // since this is a Khmer keyboard; independent vowels (grouped here
        // per Keyman's own convention, not Base/Shift); Arabic digits +
        // more symbols are one more tap away (the "#+=" / "123" key swaps
        // between Numbers and Symbols).
        Layer(name: "Numbers", rows: [
            ["១", "២", "៣", "៤", "៥", "៦", "៧", "៨", "៩", "០"],
            ["-", "/", ":", ";", "(", ")", "៛", "&", "@", "\""],
            [".", ",", "?", "!", "'", "។", "៕", "៖", "ៗ"],
            ["ឳ", "ឦ", "ឫ", "ឲ", "ឯ", "ឥ", "ឱ", "ឧ", "ឪ", "ឮ", "ឭ", "ឰ"],
        ]),
        Layer(name: "Symbols", rows: [
            ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
            ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
            ["_", "\\", "|", "~", "<", ">", "$", "£"],
        ]),
    ]
}
