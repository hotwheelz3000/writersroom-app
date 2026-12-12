//! Writers Room core: search, export, progress checks and backup import for a
//! TV show outline. Called from Swift (iOS) and Kotlin (Android) through UniFFI.
//!
//! Swift: `import AppCore`, then e.g. `searchOutline(outline: o, query: "diner")`.

uniffi::setup_scaffolding!();

use serde::Deserialize;

/// Number of acts in every episode.
pub const ACT_COUNT: u8 = 4;

// ---------------------------------------------------------------- data

#[derive(Debug, Clone, Default, PartialEq, uniffi::Record)]
pub struct CoreShow {
    pub title: String,
    pub logline: String,
    pub engine: String,
    pub notes: String,
}

#[derive(Debug, Clone, Default, PartialEq, uniffi::Record)]
pub struct CoreCharacter {
    pub id: String,
    pub name: String,
    pub role: String,
    pub want: String,
    pub flaw: String,
    pub relationships: String,
}

#[derive(Debug, Clone, Default, PartialEq, uniffi::Record)]
pub struct CoreScene {
    pub id: String,
    /// 0-based act index (0..ACT_COUNT).
    pub act: u8,
    pub text: String,
    pub who: String,
    pub change: String,
}

#[derive(Debug, Clone, Default, PartialEq, uniffi::Record)]
pub struct CoreEpisode {
    pub id: String,
    pub title: String,
    /// Scenes in story order (act, then position).
    pub scenes: Vec<CoreScene>,
}

#[derive(Debug, Clone, Default, PartialEq, uniffi::Record)]
pub struct CoreOutline {
    pub show: CoreShow,
    pub characters: Vec<CoreCharacter>,
    pub episodes: Vec<CoreEpisode>,
}

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct ActGuide {
    pub name: String,
    pub tip: String,
}

/// The four acts, with a writing tip for each.
#[uniffi::export]
pub fn act_guides() -> Vec<ActGuide> {
    [
        ("Act 1 · The setup", "Who is the lead, what's their normal, and what knocks it off course?"),
        ("Act 2 · Things get worse", "What plan do they try, and how does it backfire?"),
        ("Act 3 · Lowest point", "What's the worst thing that could happen? Make it happen."),
        ("Act 4 · The turn", "How do they win or lose, and what's changed for next episode?"),
    ]
    .iter()
    .map(|(n, t)| ActGuide { name: n.to_string(), tip: t.to_string() })
    .collect()
}

// ---------------------------------------------------------------- search

#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum HitKind {
    Show,
    Character,
    Episode,
    Scene,
}

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct SearchHit {
    pub kind: HitKind,
    /// Character, episode or scene id ("" for the show).
    pub id: String,
    /// Episode id for scene hits ("" otherwise).
    pub episode_id: String,
    pub title: String,
    pub snippet: String,
    pub score: u32,
}

/// Lowercase and strip common accents so "cafe" finds "Café".
fn fold(s: &str) -> String {
    s.chars()
        .flat_map(|c| c.to_lowercase())
        .map(|c| match c {
            'à' | 'á' | 'â' | 'ã' | 'ä' | 'å' => 'a',
            'è' | 'é' | 'ê' | 'ë' => 'e',
            'ì' | 'í' | 'î' | 'ï' => 'i',
            'ò' | 'ó' | 'ô' | 'õ' | 'ö' => 'o',
            'ù' | 'ú' | 'û' | 'ü' => 'u',
            'ñ' => 'n',
            'ç' => 'c',
            '’' | '‘' => '\'',
            other => other,
        })
        .collect()
}

/// Score `fields` (weight, text) against all words. Every word must appear in
/// some field; earlier/heavier fields and word starts score higher.
fn score(words: &[String], fields: &[(u32, &str)]) -> Option<u32> {
    let folded: Vec<(u32, String)> = fields.iter().map(|(w, t)| (*w, fold(t))).collect();
    let mut total = 0;
    for word in words {
        let mut best = 0;
        for (weight, text) in &folded {
            if let Some(pos) = text.find(word.as_str()) {
                let at_start = pos == 0
                    || !text[..pos].chars().next_back().is_some_and(char::is_alphanumeric);
                let s = weight * if at_start { 3 } else { 2 };
                best = best.max(s);
            }
        }
        if best == 0 {
            return None;
        }
        total += best;
    }
    Some(total)
}

/// A short piece of `text` around the first matching word.
fn snippet(text: &str, words: &[String]) -> String {
    let chars: Vec<char> = text.chars().collect();
    if chars.len() <= 90 {
        return text.trim().to_string();
    }
    let folded: Vec<char> = fold(text).chars().collect();
    let hay: String = folded.iter().collect();
    let start_char = words
        .iter()
        .filter_map(|w| hay.find(w.as_str()).map(|b| hay[..b].chars().count()))
        .min()
        .unwrap_or(0);
    let from = start_char.saturating_sub(30);
    let to = (from + 90).min(chars.len());
    let mut out: String = chars[from..to].iter().collect();
    out = out.trim().to_string();
    if from > 0 {
        out = format!("…{out}");
    }
    if to < chars.len() {
        out.push('…');
    }
    out
}

fn first_nonempty<'a>(items: &[&'a str]) -> &'a str {
    items.iter().find(|s| !s.trim().is_empty()).copied().unwrap_or("")
}

/// Search the whole outline. Every word in `query` must match. Best first, at most 100.
#[uniffi::export]
pub fn search_outline(outline: CoreOutline, query: String) -> Vec<SearchHit> {
    let words: Vec<String> = fold(&query).split_whitespace().map(str::to_string).collect();
    if words.is_empty() {
        return vec![];
    }
    let mut hits = Vec::new();
    let s = &outline.show;
    if let Some(sc) = score(&words, &[(5, &s.title), (3, &s.logline), (2, &s.engine), (1, &s.notes)]) {
        let body = first_nonempty(&[&s.logline, &s.engine, &s.notes]);
        hits.push(SearchHit {
            kind: HitKind::Show,
            id: String::new(),
            episode_id: String::new(),
            title: if s.title.is_empty() { "Your show".into() } else { s.title.clone() },
            snippet: snippet(body, &words),
            score: sc,
        });
    }
    for c in &outline.characters {
        let fields = [(6, c.name.as_str()), (3, &c.role), (2, &c.want), (2, &c.flaw), (1, &c.relationships)];
        if let Some(sc) = score(&words, &fields) {
            let body = format!("{} · Wants {} · Flaw {}", c.role, c.want, c.flaw);
            hits.push(SearchHit {
                kind: HitKind::Character,
                id: c.id.clone(),
                episode_id: String::new(),
                title: if c.name.is_empty() { "Unnamed character".into() } else { c.name.clone() },
                snippet: snippet(&body, &words),
                score: sc,
            });
        }
    }
    for e in &outline.episodes {
        if let Some(sc) = score(&words, &[(5, &e.title)]) {
            hits.push(SearchHit {
                kind: HitKind::Episode,
                id: e.id.clone(),
                episode_id: e.id.clone(),
                title: e.title.clone(),
                snippet: format!("{} scenes", e.scenes.len()),
                score: sc,
            });
        }
        for scene in &e.scenes {
            let fields = [(4, scene.text.as_str()), (2, &scene.who), (2, &scene.change)];
            if let Some(sc) = score(&words, &fields) {
                let act = act_guides()
                    .get(scene.act as usize)
                    .map(|g| g.name.split(" · ").next().unwrap_or("").to_string())
                    .unwrap_or_default();
                hits.push(SearchHit {
                    kind: HitKind::Scene,
                    id: scene.id.clone(),
                    episode_id: e.id.clone(),
                    title: format!("{} · {}", e.title, act),
                    snippet: snippet(first_nonempty(&[&scene.text, &scene.change, &scene.who]), &words),
                    score: sc,
                });
            }
        }
    }
    hits.sort_by(|a, b| b.score.cmp(&a.score).then_with(|| a.title.cmp(&b.title)));
    hits.truncate(100);
    hits
}

// ---------------------------------------------------------------- progress

#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct EpisodeProgress {
    pub scenes_per_act: Vec<u32>,
    pub total_scenes: u32,
    /// 0-based indexes of acts with no scenes.
    pub empty_acts: Vec<u8>,
    /// Scenes with no "what changes" filled in.
    pub missing_change: u32,
    /// 0-100: how complete the outline looks.
    pub percent: u8,
    /// One plain-language next step.
    pub next_step: String,
}

/// How far along an episode is. Aims for about 4 scenes per act.
#[uniffi::export]
pub fn episode_progress(episode: CoreEpisode) -> EpisodeProgress {
    let mut per = vec![0u32; ACT_COUNT as usize];
    let mut missing: u32 = 0;
    for s in &episode.scenes {
        let i = (s.act as usize).min(ACT_COUNT as usize - 1);
        per[i] += 1;
        if s.change.trim().is_empty() {
            missing += 1;
        }
    }
    let total: u32 = per.iter().sum();
    let empty: Vec<u8> = per.iter().enumerate().filter(|(_, n)| **n == 0).map(|(i, _)| i as u8).collect();
    // Each act counts up to 4 scenes; scenes missing a change count half.
    let filled: u32 = per.iter().map(|n| (*n).min(4)).sum();
    let max = 4 * ACT_COUNT as u32;
    let mut pct = filled * 100 / max;
    if let Some(share) = (missing * 100).checked_div(total) {
        pct = pct.saturating_sub(share / 4);
    }
    let guides = act_guides();
    let next = if total == 0 {
        "Add your first scene to Act 1.".to_string()
    } else if let Some(i) = empty.first() {
        format!("{} has no scenes yet.", guides[*i as usize].name)
    } else if missing > 0 {
        format!(
            "{missing} scene{} {} missing what changes.",
            if missing == 1 { "" } else { "s" },
            if missing == 1 { "is" } else { "are" }
        )
    } else if let Some((i, _)) = per.iter().enumerate().find(|(_, n)| **n < 3) {
        format!("{} could use another scene or two.", guides[i].name)
    } else {
        "Outline looks solid. Time to write the script.".to_string()
    };
    EpisodeProgress {
        scenes_per_act: per,
        total_scenes: total,
        empty_acts: empty,
        missing_change: missing,
        percent: pct.min(100) as u8,
        next_step: next,
    }
}

/// Plain-language gaps in a character ("Needs a want", "Needs a flaw").
#[uniffi::export]
pub fn character_gaps(character: CoreCharacter) -> Vec<String> {
    let mut out = vec![];
    if character.name.trim().is_empty() {
        out.push("Needs a name".to_string());
    }
    if character.want.trim().is_empty() {
        out.push("Needs a want".to_string());
    }
    if character.flaw.trim().is_empty() {
        out.push("Needs a flaw".to_string());
    }
    out
}

// ---------------------------------------------------------------- export

fn act_name(i: u8) -> String {
    act_guides().get(i as usize).map(|g| g.name.clone()).unwrap_or_default()
}

/// The whole outline as plain text, ready to paste anywhere.
#[uniffi::export]
pub fn export_text(outline: CoreOutline) -> String {
    let s = &outline.show;
    let mut l: Vec<String> = vec![];
    let title = if s.title.trim().is_empty() { "Untitled show" } else { s.title.trim() };
    l.push(title.to_uppercase());
    l.push(String::new());
    for (label, v) in [("LOGLINE", &s.logline), ("ENGINE", &s.engine), ("NOTES", &s.notes)] {
        if !v.trim().is_empty() {
            l.push(format!("{label}: {}", v.trim()));
        }
    }
    if !outline.characters.is_empty() {
        l.push(String::new());
        l.push("CHARACTERS".into());
        for c in &outline.characters {
            let mut line = format!("- {}", if c.name.is_empty() { "?" } else { &c.name });
            if !c.role.is_empty() {
                line += &format!(" ({})", c.role);
            }
            if !c.want.is_empty() {
                line += &format!(". Wants: {}", c.want);
            }
            if !c.flaw.is_empty() {
                line += &format!(". Flaw: {}", c.flaw);
            }
            line.push('.');
            if !c.relationships.is_empty() {
                line += &format!(" {}", c.relationships);
            }
            l.push(line);
        }
    }
    for (n, e) in outline.episodes.iter().enumerate() {
        l.push(String::new());
        l.push(format!("EPISODE {}: {}", n + 1, if e.title.is_empty() { "Untitled" } else { &e.title }));
        for act in 0..ACT_COUNT {
            l.push(act_name(act).to_uppercase());
            let scenes: Vec<&CoreScene> = e.scenes.iter().filter(|s| s.act == act).collect();
            if scenes.is_empty() {
                l.push("  (no scenes yet)".into());
            }
            for (i, sc) in scenes.iter().enumerate() {
                let mut line = format!("  {}. {}", i + 1, sc.text.trim());
                if !sc.who.trim().is_empty() {
                    line += &format!(" [{}]", sc.who.trim());
                }
                if !sc.change.trim().is_empty() {
                    line += &format!(" → {}", sc.change.trim());
                }
                l.push(line);
            }
        }
    }
    l.join("\n")
}

/// One episode as a Fountain file (opens in Final Draft, Highland, WriterSolo
/// and most script apps): title page, act sections and one synopsis per scene.
#[uniffi::export]
pub fn export_fountain(outline: CoreOutline, episode_id: String) -> String {
    let s = &outline.show;
    let Some(e) = outline.episodes.iter().find(|e| e.id == episode_id) else {
        return String::new();
    };
    let mut l: Vec<String> = vec![];
    let show = if s.title.trim().is_empty() { "Untitled show" } else { s.title.trim() };
    l.push(format!("Title: {show}"));
    l.push(format!("Episode: {}", e.title.trim()));
    if !s.logline.trim().is_empty() {
        l.push(format!("Notes: {}", s.logline.trim()));
    }
    l.push("Draft: Outline".into());
    l.push(String::new());
    for act in 0..ACT_COUNT {
        l.push(format!("# {}", act_name(act)));
        l.push(String::new());
        for sc in e.scenes.iter().filter(|x| x.act == act) {
            // Fountain sections and synopses are single lines.
            let one = |t: &str| t.split_whitespace().collect::<Vec<_>>().join(" ");
            l.push(format!("## {}", one(&sc.text)));
            if !sc.who.trim().is_empty() {
                l.push(format!("= With: {}", one(&sc.who)));
            }
            if !sc.change.trim().is_empty() {
                l.push(format!("= Changes: {}", one(&sc.change)));
            }
            l.push(String::new());
        }
    }
    l.join("\n")
}

// ---------------------------------------------------------------- import

#[derive(Debug, thiserror::Error, uniffi::Error)]
pub enum ImportError {
    #[error("That isn't an Outline builder backup.")]
    NotABackup,
}

#[derive(Deserialize, Default)]
#[serde(default)]
struct WebShow {
    title: String,
    logline: String,
    engine: String,
    notes: String,
}
#[derive(Deserialize, Default)]
#[serde(default)]
struct WebChar {
    id: String,
    name: String,
    role: String,
    want: String,
    flaw: String,
    rel: String,
}
#[derive(Deserialize, Default)]
#[serde(default)]
struct WebScene {
    id: String,
    text: String,
    who: String,
    change: String,
}
#[derive(Deserialize, Default)]
#[serde(default)]
struct WebAct {
    scenes: Vec<WebScene>,
}
#[derive(Deserialize, Default)]
#[serde(default)]
struct WebEp {
    id: String,
    title: String,
    acts: Vec<WebAct>,
}
#[derive(Deserialize)]
struct WebBackup {
    show: WebShow,
    #[serde(default)]
    chars: Vec<WebChar>,
    #[serde(default)]
    eps: Vec<WebEp>,
}

/// Read a backup copied from the Outline builder web page.
#[uniffi::export]
pub fn import_web_backup(json: String) -> Result<CoreOutline, ImportError> {
    let b: WebBackup = serde_json::from_str(json.trim()).map_err(|_| ImportError::NotABackup)?;
    let mut n = 0;
    let mut next_id = |given: &str| {
        n += 1;
        if given.is_empty() { format!("import-{n}") } else { given.to_string() }
    };
    let characters = b
        .chars
        .into_iter()
        .map(|c| CoreCharacter {
            id: next_id(&c.id),
            name: c.name,
            role: c.role,
            want: c.want,
            flaw: c.flaw,
            relationships: c.rel,
        })
        .collect();
    let episodes = b
        .eps
        .into_iter()
        .map(|e| {
            let id = next_id(&e.id);
            let mut scenes = vec![];
            for (ai, a) in e.acts.into_iter().enumerate() {
                for s in a.scenes {
                    scenes.push(CoreScene {
                        id: next_id(&s.id),
                        act: (ai as u8).min(ACT_COUNT - 1),
                        text: s.text,
                        who: s.who,
                        change: s.change,
                    });
                }
            }
            CoreEpisode { id, title: e.title, scenes }
        })
        .collect();
    Ok(CoreOutline {
        show: CoreShow { title: b.show.title, logline: b.show.logline, engine: b.show.engine, notes: b.show.notes },
        characters,
        episodes,
    })
}

// ---------------------------------------------------------------- tests

#[cfg(test)]
mod tests {
    use super::*;

    fn scene(id: &str, act: u8, text: &str, change: &str) -> CoreScene {
        CoreScene { id: id.into(), act, text: text.into(), who: "Marcus".into(), change: change.into() }
    }

    fn sample() -> CoreOutline {
        CoreOutline {
            show: CoreShow {
                title: "Night shift".into(),
                logline: "A cook takes over a failing diner.".into(),
                ..Default::default()
            },
            characters: vec![CoreCharacter {
                id: "c1".into(),
                name: "Dolores".into(),
                role: "Waitress".into(),
                want: "Things to stay the same".into(),
                flaw: String::new(),
                relationships: String::new(),
            }],
            episodes: vec![CoreEpisode {
                id: "e1".into(),
                title: "Pilot".into(),
                scenes: vec![
                    scene("s1", 0, "Marcus gets fired from the Café.", "Out of options"),
                    scene("s2", 0, "Uncle leaves him the diner.", ""),
                    scene("s3", 1, "Inspector at 2am.", "Needs Dolores"),
                ],
            }],
        }
    }

    #[test]
    fn four_act_guides() {
        assert_eq!(act_guides().len(), ACT_COUNT as usize);
    }

    #[test]
    fn search_finds_scenes_accent_free_and_needs_all_words() {
        let hits = search_outline(sample(), "cafe".into());
        assert_eq!(hits.len(), 1);
        assert_eq!(hits[0].kind, HitKind::Scene);
        assert_eq!(hits[0].episode_id, "e1");
        assert!(search_outline(sample(), "diner zebra".into()).is_empty());
        assert!(search_outline(sample(), "   ".into()).is_empty());
    }

    #[test]
    fn search_ranks_names_above_mentions() {
        let hits = search_outline(sample(), "dolores".into());
        assert_eq!(hits[0].kind, HitKind::Character);
        assert!(hits.iter().any(|h| h.kind == HitKind::Scene));
    }

    #[test]
    fn snippet_trims_long_text() {
        let long = format!("{} the diner {}", "x ".repeat(60), "y ".repeat(60));
        let s = snippet(&long, &["diner".into()]);
        assert!(s.contains("diner") && s.starts_with('…') && s.ends_with('…'));
    }

    #[test]
    fn progress_counts_and_suggests() {
        let p = episode_progress(sample().episodes[0].clone());
        assert_eq!(p.scenes_per_act, vec![2, 1, 0, 0]);
        assert_eq!(p.empty_acts, vec![2, 3]);
        assert_eq!(p.missing_change, 1);
        assert!(p.next_step.starts_with("Act 3"));
        let empty = episode_progress(CoreEpisode::default());
        assert_eq!(empty.percent, 0);
        assert_eq!(empty.next_step, "Add your first scene to Act 1.");
    }

    #[test]
    fn gaps_list_missing_fields() {
        assert_eq!(character_gaps(sample().characters[0].clone()), vec!["Needs a flaw"]);
    }

    #[test]
    fn text_export_has_everything() {
        let t = export_text(sample());
        assert!(t.starts_with("NIGHT SHIFT"));
        assert!(t.contains("- Dolores (Waitress). Wants: Things to stay the same."));
        assert!(t.contains("  1. Marcus gets fired from the Café. [Marcus] → Out of options"));
        assert!(t.contains("ACT 3 · LOWEST POINT\n  (no scenes yet)"));
    }

    #[test]
    fn fountain_export() {
        let f = export_fountain(sample(), "e1".into());
        assert!(f.starts_with("Title: Night shift\nEpisode: Pilot"));
        assert!(f.contains("# Act 2 · Things get worse\n\n## Inspector at 2am.\n= With: Marcus\n= Changes: Needs Dolores"));
        assert!(export_fountain(sample(), "nope".into()).is_empty());
    }

    #[test]
    fn imports_web_backup() {
        let json = r#"{"sample":true,"show":{"title":"Night shift","logline":"L","engine":"E","notes":""},
          "chars":[{"id":"a","name":"Marcus","role":"Lead","want":"Respect","flaw":"Fakes it","rel":"x"}],
          "eps":[{"id":"e1","title":"Pilot","acts":[{"scenes":[{"id":"s","text":"Fired","who":"M","change":"Out"}]},{"scenes":[]},{"scenes":[{"text":"Late"}]}]}]}"#;
        let o = import_web_backup(json.into()).expect("imports");
        assert_eq!(o.show.title, "Night shift");
        assert_eq!(o.characters[0].relationships, "x");
        assert_eq!(o.episodes[0].scenes.len(), 2);
        assert_eq!(o.episodes[0].scenes[1].act, 2);
        assert!(!o.episodes[0].scenes[1].id.is_empty());
        assert!(import_web_backup("hello".into()).is_err());
    }
}
