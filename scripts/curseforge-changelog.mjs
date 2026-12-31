#!/usr/bin/env node
// Turns a CHANGELOG.md in bumpy's format (stdin) into the changelog CurseForge
// shows (stdout). scripts/package.sh runs it for every build.
//
//   node scripts/curseforge-changelog.mjs < CHANGELOG.md       the newest 10 releases
//   node scripts/curseforge-changelog.mjs 3 < CHANGELOG.md     the newest 3
//
// CurseForge shows HTML tags as text, and a list with a blank line anywhere in
// it gets each bullet on a line of its own, above its text. So: no HTML, and no
// blank lines inside a list. An entry's detail follows its title after a hard
// line break (two trailing spaces).
import { readFileSync } from "node:fs";

const FULL_CHANGELOG = "https://github.com/Shtian/bff-wow/blob/main/CHANGELOG.md";
const LONGEST_BOLD_TITLE = 120;
const GROUPS = [
  ["major", "Big update"],
  ["minor", "New"],
  ["patch", "Improvements and fixes"],
];

const keep = Number(process.argv[2] ?? 10);
if (!Number.isInteger(keep) || keep < 1) {
  console.error("usage: node scripts/curseforge-changelog.mjs [releases] < CHANGELOG.md");
  process.exit(2);
}

function parse(text) {
  const releases = [];
  let release, entry;
  for (const line of text.split(/\r?\n/)) {
    const version = line.match(/^## +(\S+)\s*$/);
    const date = line.match(/^<sub>\s*(.*?)\s*<\/sub>\s*$/);
    const bullet = line.match(/^- \*\((\w+)\)\*\s*(.*)$/);
    if (version) {
      release = { version: version[1], date: "", intro: [], entries: [] };
      releases.push(release);
      entry = undefined;
    } else if (!release) {
      continue;
    } else if (date) {
      release.date = date[1];
    } else if (bullet) {
      entry = { level: bullet[1], paragraphs: [bullet[2]] };
      release.entries.push(entry);
    } else if (line.trim() === "") {
      entry?.paragraphs.push("");
    } else if (entry) {
      const last = entry.paragraphs.length - 1;
      entry.paragraphs[last] = `${entry.paragraphs[last]} ${line.trim()}`.trim();
    } else {
      release.intro.push(line.trim());
    }
  }
  return releases;
}

function heading({ version, date }) {
  const beta = version.match(/^(\d+\.\d+\.\d+)-beta-(\w+)$/);
  const name = beta ? `${beta[1]} beta (${beta[2]})` : version;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) return `## ${name}`;
  const day = new Intl.DateTimeFormat("en-GB", { dateStyle: "long", timeZone: "UTC" }).format(new Date(date));
  return `## ${name} – ${day}`;
}

// The same split as What's new (Core/Changelog.lua): the first paragraph is the
// title, or its first sentence when there's only one paragraph.
function bullet({ paragraphs }) {
  let [title, ...detail] = paragraphs.filter(Boolean);
  title = title.replace(/^Internal:\s*(.)/, (_, first) => first.toUpperCase());
  if (detail.length === 0) {
    const sentences = title.match(/^(.+?[.!?])\s+([A-Z].*)$/);
    if (sentences) [title, detail] = [sentences[1], [sentences[2]]];
  }
  if (title.length <= LONGEST_BOLD_TITLE) title = `**${title.replaceAll("**", "").replace(/\.$/, "")}**`;
  return `- ${[title, ...detail].join("  \n  ")}`;
}

function section(release) {
  const shown = release.entries.filter(
    ({ level, paragraphs }) => paragraphs.some(Boolean)
      && (level === "major" || !paragraphs.find(Boolean).startsWith("Internal:")),
  );
  const blocks = [heading(release)];
  if (release.intro.length > 0) blocks.push(`*${release.intro.join(" ")}*`);
  for (const [level, name] of GROUPS) {
    const entries = shown.filter((entry) => entry.level === level);
    if (entries.length > 0) blocks.push(`### ${name}`, entries.map(bullet).join("\n"));
  }
  if (shown.length === 0) blocks.push("Work behind the scenes. Nothing changes in game.");
  return blocks.join("\n\n");
}

const releases = parse(readFileSync(0, "utf8"));
if (releases.length === 0) {
  console.error("No releases in the changelog");
  process.exit(1);
}
const blocks = releases.slice(0, keep).map(section);
if (releases.length > keep) blocks.push(`Looking for an older release? See the [full changelog](${FULL_CHANGELOG}).`);
console.log(blocks.join("\n\n"));
