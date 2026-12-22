// The only file you need to edit to change the language.
// Each layer is rows of keys; each key is the string inserted when tapped.
// NOTE: this Khmer layout is a simple starting point, not the official NiDA
// layout. Check it with a native speaker and adjust.

struct Layer {
    let name: String
    let rows: [[String]]
}

enum Layout {
    static let layers: [Layer] = [
        Layer(name: "Base", rows: [
            ["ឆ", "ឹ", "េ", "រ", "ត", "យ", "ុ", "ិ", "ោ", "ផ"],
            ["ា", "ស", "ដ", "ថ", "ង", "ហ", "្", "ក", "ល", "ើ"],
            ["ខ", "ច", "វ", "ប", "ន", "ម", "ំ", "។"],
        ]),
        Layer(name: "Shift", rows: [
            ["ឈ", "ឺ", "ែ", "ឬ", "ទ", "ួ", "ូ", "ី", "ៅ", "ភ"],
            ["ាំ", "ៃ", "ឌ", "ធ", "អ", "ះ", "ញ", "គ", "ឡ", "ោះ"],
            ["ឃ", "ជ", "ព", "ឞ", "ណ", "ម", "ុំ", "៕"],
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
