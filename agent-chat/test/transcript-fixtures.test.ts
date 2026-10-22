// Shared transcript fixtures: the page's foldEvent/groupTurns and the native
// chat's TranscriptFold/TranscriptTurnGrouping (Packages/macOS/CmuxSidecarChat)
// must turn the same events into the same blocks and turns. Each
// fixtures/transcript/<name>.events.json has an <name>.expected.json written
// from this page's code; the Swift tests read the same files.
//
// After an intended change to the fold, regenerate with:
//   UPDATE_TRANSCRIPT_FIXTURES=1 bun test/transcript-fixtures.test.ts
import { readdirSync, readFileSync, writeFileSync } from "node:fs";

(globalThis as any).location ??= { pathname: "/" };
const { foldEvent } = await import("../src/session");
const { activityRowLabel, groupTurns, summarizeTurnActivity } = await import("../src/turns");

const dir = `${import.meta.dir}/fixtures/transcript`;
const update = process.env.UPDATE_TRANSCRIPT_FIXTURES === "1";

/** JSON with sorted keys, so files diff cleanly and compare by content. */
function canonical(value: unknown): string {
  const sort = (v: unknown): unknown => {
    if (Array.isArray(v)) return v.map(sort);
    if (v && typeof v === "object") {
      return Object.fromEntries(Object.keys(v as object).sort().map((k) => [k, sort((v as Record<string, unknown>)[k])]));
    }
    return v;
  };
  return `${JSON.stringify(sort(value), null, 2)}\n`;
}

const fixtures = readdirSync(dir).filter((name) => name.endsWith(".events.json")).sort();
if (!fixtures.length) throw new Error(`no fixtures in ${dir}`);

const failures: string[] = [];
for (const name of fixtures) {
  const fixture = JSON.parse(readFileSync(`${dir}/${name}`, "utf8"));
  const blocks = fixture.events.reduce(foldEvent, []);
  const turns = groupTurns(blocks, fixture.status).map((turn) => ({
    ...turn,
    summary: summarizeTurnActivity(turn.activity),
    rows: turn.activity.map(activityRowLabel),
  }));
  const actual = canonical(JSON.parse(JSON.stringify({ blocks, turns })));
  const expectedPath = `${dir}/${name.replace(/\.events\.json$/, ".expected.json")}`;
  if (update) {
    writeFileSync(expectedPath, actual);
    continue;
  }
  let expected = "";
  try {
    expected = readFileSync(expectedPath, "utf8");
  } catch {
    failures.push(`${name}: missing ${expectedPath}; run with UPDATE_TRANSCRIPT_FIXTURES=1`);
    continue;
  }
  if (expected !== actual) failures.push(`${name}: fold or grouping differs from ${expectedPath}`);
}

if (failures.length) throw new Error(failures.join("\n"));
console.log(`${fixtures.length} transcript fixtures ${update ? "written" : "match"}`);
