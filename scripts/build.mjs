import { mkdirSync, readFileSync, writeFileSync } from "node:fs";

const root = new URL("../", import.meta.url);
const readJSON = (path) => JSON.parse(readFileSync(new URL(path, root), "utf8"));
const requireThat = (condition, message) => {
  if (!condition) throw new Error(message);
};

const levels = ["lite", "standard", "strict"];
const config = readJSON("rules/list.json");
const source = ["junk", "promotion"].flatMap((folder) =>
  readJSON("rules/" + folder + ".json").map((rule) => ({ ...rule, folder })),
);
const ids = new Set();
const patterns = new Set();

for (const rule of source) {
  requireThat(/^[a-z][a-z0-9-]+$/.test(rule.id) && !ids.has(rule.id), "Invalid or duplicate ID: " + rule.id);
  requireThat(levels.includes(rule.level) && rule.category?.trim(), "Invalid level or category: " + rule.id);
  requireThat(typeof rule.pattern === "string" && rule.pattern.trim() === rule.pattern && rule.pattern.length > 0, "Invalid pattern: " + rule.id);
  rule.pattern = rule.pattern.replace(/\{\{([a-z]+)\}\}/g, (_, key) => {
    const fragment = config.fragments[key];
    requireThat(typeof fragment === "string" && fragment.length > 0, "Unknown fragment: " + key);
    return fragment;
  });
  requireThat(!patterns.has(rule.pattern), "Duplicate pattern: " + rule.id);
  ids.add(rule.id);
  patterns.add(rule.pattern);
}

const check = process.argv.includes("--check");
requireThat(process.argv.slice(2).every((arg) => arg === "--check"), "Usage: node scripts/build.mjs [--check]");
if (!check) mkdirSync(new URL("dist/", root), { recursive: true });

for (const [index, level] of levels.entries()) {
  const selected = source.filter((rule) => levels.indexOf(rule.level) <= index);
  const { name, description } = config.lists[level];
  const payload = {
    format: "simply-filter-sms-filters",
    version: 2,
    exportedAt: config.exportedAt,
    appVersion: config.appVersion,
    name,
    description,
    author: config.author,
    homepage: config.homepage,
    locale: config.locale,
    filters: selected.map((rule) => ({
      text: rule.pattern,
      type: "deny",
      folder: rule.folder,
      target: "body",
      matching: "regex",
    })),
  };
  const file = new URL("dist/cn-sms-" + level + ".sfsfilters", root);
  const bytes = JSON.stringify(payload, null, 2) + "\n";
  if (check) {
    requireThat(readFileSync(file, "utf8") === bytes, "Stale output: " + file.pathname);
  } else {
    writeFileSync(file, bytes);
  }
  const junk = selected.filter((rule) => rule.folder === "junk").length;
  console.log(level + ": " + selected.length + " rules (" + (selected.length - junk) + " promotion, " + junk + " junk)");
}
