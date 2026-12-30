.pragma library

// Scores how well a name matches what you typed. Bigger is better and
// 0 means it doesn't match at all.

// Small letters without accents, so "cafe" finds "Café".
function plain(text) {
    return (text || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
}

// With exact on, letters with gaps between them don't count.
function points(name, typed, exact) {
    name = plain(name);
    typed = plain(typed).trim();
    if (name === "" || typed === "")
        return 0;
    if (name === typed)
        return 100;
    if (name.startsWith(typed))
        return 90;

    const words = name.split(/[^\p{L}\p{N}]+/u).filter(word => word !== "");
    if (words.some(word => word.startsWith(typed)))
        return 75;
    // First letters, like "lw" for LibreOffice Writer.
    if (typed.length > 1 && words.map(word => word[0]).join("").startsWith(typed))
        return 65;
    if (name.includes(typed))
        return 50;
    const parts = typed.split(/\s+/);
    if (parts.length > 1 && parts.every(part => name.includes(part)))
        return 45;
    return !exact && inOrder(name, typed) ? 20 : 0;
}

// True if all the letters are there in the right order: "frfx" in "firefox".
// The first letter has to match, or almost anything would count.
function inOrder(name, typed) {
    if (typed.length < 3 || name[0] !== typed[0])
        return false;
    let place = 0;
    for (const letter of name) {
        if (letter === typed[place])
            place += 1;
    }
    return place >= typed.length;
}

// The best score out of a few names.
function best(names, typed) {
    let most = 0;
    for (const name of names)
        most = Math.max(most, points(name, typed, true));
    return most;
}

// The emoji list has search words after each name: "sunglasses dark
// sunglasses". Leaving out repeated words makes it read better.
function tidyName(name) {
    const seen = [];
    const words = [];
    for (const word of name.split(" ")) {
        const bare = word.toLowerCase().replace(/[^\p{L}\p{N}]/gu, "");
        if (seen.includes(bare))
            continue;
        seen.push(bare);
        words.push(word);
    }
    return words.join(" ");
}
