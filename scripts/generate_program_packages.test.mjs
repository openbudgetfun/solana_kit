import assert from "node:assert/strict";
import * as fs from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { mock, test } from "node:test";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const rendererDir = join(root, "packages/codama-renderers-dart");
let importId = 0;

async function runGenerator(t, { check = true, generated = "fresh", existing = "stale", fail = false, program = "system", idl = { kind: "rootNode", program: {} }, packageName } = {}) {
  const fixture = fs.mkdtempSync(join(tmpdir(), "program-generator-test-"));
  const fixtureRoot = join(fixture, "repo");
  const privateTmp = join(fixture, "tmp");
  const packageDir = packageName ?? `solana_kit_${program.replace(/-/g, "_")}`;
  const generatedDir = join(fixtureRoot, `packages/${packageDir}/lib/src/generated`);
  const previousArgv = process.argv;
  const previousExitCode = process.exitCode;
  const renderedRoots = [];

  t.after(() => fs.rmSync(fixture, { recursive: true, force: true }));
  fs.mkdirSync(join(fixtureRoot, `.repos/solana-program/${program}`), { recursive: true });
  fs.mkdirSync(join(generatedDir, "nested"), { recursive: true });
  fs.mkdirSync(privateTmp);
  fs.writeFileSync(join(fixtureRoot, `.repos/solana-program/${program}/idl.json`), JSON.stringify(idl));
  fs.writeFileSync(join(generatedDir, "output.dart"), existing);
  fs.writeFileSync(join(generatedDir, "nested/output.dart"), existing);

  function mapPath(file) {
    if (file === root || file.startsWith(`${root}/`)) return join(fixtureRoot, file.slice(root.length));
    return file;
  }

  const fsMock = mock.module("fs", {
    namedExports: {
      cpSync: (src, dest, ...args) => fs.cpSync(mapPath(src), mapPath(dest), ...args),
      existsSync: file => fs.existsSync(mapPath(file)),
      mkdtempSync: (prefix, ...args) => fs.mkdtempSync(prefix, ...args),
      readFileSync: (file, ...args) => fs.readFileSync(mapPath(file), ...args),
      readdirSync: (file, ...args) => fs.readdirSync(mapPath(file), ...args),
      rmSync: (file, ...args) => fs.rmSync(mapPath(file), ...args),
      statSync: (file, ...args) => fs.statSync(mapPath(file), ...args),
    },
  });
  const osMock = mock.module("os", { namedExports: { tmpdir: () => privateTmp } });
  const rendererMock = mock.module(join(rendererDir, "dist/index.node.js"), {
    namedExports: {
      renderVisitor(output, options) {
        return (root) => {
          if (fail) throw new Error("renderer rejected IDL");
          renderedRoots.push({ output, options, root });
          const target = mapPath(output);
          fs.rmSync(target, { recursive: true, force: true });
          fs.mkdirSync(join(target, "nested"), { recursive: true });
          fs.writeFileSync(join(target, "output.dart"), generated);
          fs.writeFileSync(join(target, "nested/output.dart"), generated);
        };
      },
    },
  });
  const visitorsMock = mock.module(join(rendererDir, "node_modules/@codama/visitors-core/dist/index.node.mjs"), {
    namedExports: { visit: (rootNode, visitor) => visitor(rootNode) },
  });
  const nodesMock = mock.module(join(rendererDir, "node_modules/@codama/nodes/dist/index.node.mjs"), {
    namedExports: Object.fromEntries([
      "accountNode", "arrayTypeNode", "definedTypeLinkNode", "definedTypeNode",
      "enumEmptyVariantTypeNode", "enumTypeNode", "instructionArgumentNode",
      "numberTypeNode", "prefixedCountNode", "structFieldTypeNode", "structTypeNode",
    ].map(name => [name, (...args) => ({ kind: name, args })])),
  });
  t.after(() => {
    nodesMock.restore();
    visitorsMock.restore();
    rendererMock.restore();
    osMock.restore();
    fsMock.restore();
    process.argv = previousArgv;
    process.exitCode = previousExitCode;
  });

  process.argv = [process.execPath, "generate_program_packages.mjs", `--program=${program}`, ...(check ? ["--check"] : [])];
  process.exitCode = undefined;
  await import(`./generate_program_packages.mjs?case=${++importId}`);

  return {
    exitCode: process.exitCode ?? 0,
    output: fs.readFileSync(join(generatedDir, "output.dart"), "utf8"),
    temporaryEntries: fs.readdirSync(privateTmp),
    renderedRoots,
  };
}

test("check mode reports generated output drift without changing the workspace", async (t) => {
  const result = await runGenerator(t);

  assert.equal(result.exitCode, 1);
  assert.equal(result.output, "stale");
  assert.deepEqual(result.temporaryEntries, []);
});

test("check mode succeeds when generated output is current", async (t) => {
  const result = await runGenerator(t, { existing: "fresh" });

  assert.equal(result.exitCode, 0);
  assert.equal(result.output, "fresh");
  assert.deepEqual(result.temporaryEntries, []);
});

test("render failures make generation fail and clean temporary output", async (t) => {
  const result = await runGenerator(t, { fail: true });

  assert.equal(result.exitCode, 1);
  assert.equal(result.output, "stale");
  assert.deepEqual(result.temporaryEntries, []);
});

test("write mode updates generated output", async (t) => {
  const result = await runGenerator(t, { check: false });

  assert.equal(result.exitCode, 0);
  assert.equal(result.output, "fresh");
  assert.deepEqual(result.temporaryEntries, []);
});

function associatedTokenProgram() {
  return {
    kind: "programNode",
    name: "associatedToken",
    publicKey: "ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL",
    accounts: [],
    instructions: [
      { name: "createAssociatedToken" },
      { name: "createAssociatedTokenIdempotent" },
      { name: "recoverNestedAssociatedToken" },
      { name: "createAssociatedTokenWithArgs" },
    ],
    pdas: [{ name: "associatedToken" }],
    errors: [{ name: "invalidOwner" }],
    definedTypes: [{ name: "createMode" }],
  };
}

function tokenIdl() {
  return {
    kind: "rootNode",
    program: { name: "token", accounts: [] },
    additionalPrograms: [associatedTokenProgram()],
  };
}

// The Token-2022 account TLV region is `remainderOption(hiddenPrefix(array))`;
// only the inner array is retargeted so the option and hidden-prefix framing
// keep coming from the IDL.
function token2022Idl(accountNames) {
  return {
    kind: "rootNode",
    program: {
      accounts: accountNames.map((name) => ({
        name,
        data: {
          fields: [
            {
              name: "extensions",
              type: {
                kind: "remainderOptionTypeNode",
                item: {
                  kind: "hiddenPrefixTypeNode",
                  type: {
                    kind: "arrayTypeNode",
                    item: { kind: "definedTypeLinkNode", name: "extension" },
                    count: { kind: "remainderCountNode" },
                  },
                  prefix: [],
                },
              },
            },
          ],
        },
      })),
    },
    additionalPrograms: [associatedTokenProgram()],
  };
}

test("token omits the validated redundant associatedToken additional program", async (t) => {
  const result = await runGenerator(t, {
    program: "token",
    idl: tokenIdl(),
    existing: "fresh",
  });

  assert.equal(result.exitCode, 0);
  const { root: renderedIdl } = result.renderedRoots[0];
  assert.equal(renderedIdl.program.name, "token");
  assert.deepEqual(renderedIdl.additionalPrograms, []);
});

test("token rejects an IDL with extra additionalPrograms", async (t) => {
  const extraProgram = tokenIdl();
  extraProgram.additionalPrograms.push({
    kind: "programNode",
    name: "otherProgram",
    publicKey: "11111111111111111111111111111111",
  });
  assert.equal((await runGenerator(t, { program: "token", idl: extraProgram })).exitCode, 1);
});

test("token rejects an IDL with unexpected associatedToken address", async (t) => {
  const wrongAddress = tokenIdl();
  wrongAddress.additionalPrograms[0].publicKey = "11111111111111111111111111111111";
  assert.equal((await runGenerator(t, { program: "token", idl: wrongAddress })).exitCode, 1);
});

test("token rejects an IDL with unexpected associatedToken instructions", async (t) => {
  const newInstruction = tokenIdl();
  newInstruction.additionalPrograms[0].instructions.push({ name: "unexpectedAtaInstruction" });
  assert.equal((await runGenerator(t, { program: "token", idl: newInstruction })).exitCode, 1);
});

test("token rejects an IDL missing associatedToken additionalProgram", async (t) => {
  const missingAdditional = tokenIdl();
  missingAdditional.additionalPrograms = [];
  assert.equal((await runGenerator(t, { program: "token", idl: missingAdditional })).exitCode, 1);
});

test("unrelated programs do not omit additionalPrograms", async (t) => {
  const secondary = {
    kind: "programNode",
    name: "extra",
    publicKey: "11111111111111111111111111111111",
  };
  const result = await runGenerator(t, {
    program: "system",
    idl: { kind: "rootNode", program: { name: "system" }, additionalPrograms: [secondary] },
    existing: "fresh",
  });

  assert.equal(result.exitCode, 0);
  assert.deepEqual(result.renderedRoots[0].root.additionalPrograms, [secondary]);
});

test("token-2022 retargets the TLV region at the hand-written link and omits associatedToken", async (t) => {
  const idl = token2022Idl(["mint", "token"]);
  // Matching fixture content keeps `--check` succeeding; the assertions below
  // inspect what the generator handed to the renderer.
  const result = await runGenerator(t, {
    program: "token-2022",
    idl,
    existing: "fresh",
  });

  assert.equal(result.exitCode, 0);
  const { options, root: renderedIdl } = result.renderedRoots[0];

  assert.deepEqual(renderedIdl.additionalPrograms, []);
  // The retarget happens on the root the generator passes to the renderer.
  assert.equal(renderedIdl.program.accounts.length, 2);
  for (const account of renderedIdl.program.accounts) {
    const field = account.data.fields[0];
    // The wrappers survive: only the array inside the hidden prefix changes,
    // so the option and hidden-prefix framing keep coming from the IDL.
    assert.equal(field.type.kind, "remainderOptionTypeNode");
    assert.equal(field.type.item.kind, "hiddenPrefixTypeNode");
    assert.equal(field.type.item.type.kind, "definedTypeLinkNode");
    assert.equal(field.type.item.type.name, "token2022Extensions");
  }

  assert.deepEqual(options.linkOverrides, {
    token2022Extensions: {
      path: "src/extensions.dart",
      type: "List<Extension>",
      encoder: "getExtensionsEncoder()",
      decoder: "getExtensionsDecoder()",
    },
  });
});

test("token-2022 rejects an IDL that drifts from the expected TLV shape", async (t) => {
  // A renamed inner link means the retarget silently stopped matching, so the
  // generator must fail rather than emit accounts that decode extensions wrong.
  const idl = token2022Idl(["mint", "token"]);
  idl.program.accounts[0].data.fields[0].type.item.type.item.name = "renamed";

  const result = await runGenerator(t, { program: "token-2022", idl });

  assert.equal(result.exitCode, 1);
});

test("token-2022 rejects an IDL that drifts from the expected associatedToken surface", async (t) => {
  const driftedAta = token2022Idl(["mint", "token"]);
  driftedAta.additionalPrograms[0].errors.push({ name: "unexpectedError" });

  const result = await runGenerator(t, { program: "token-2022", idl: driftedAta });

  assert.equal(result.exitCode, 1);
});
