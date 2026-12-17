#!/usr/bin/env node
// Generates Dart program packages from Codama IDLs using codama-renderers-dart.
// Usage: node scripts/generate_program_packages.mjs [--check] [--program=<repo>]
//   --check: only report which packages would change, don't write files
//   --program: only generate the package for the selected repository
import { cpSync, existsSync, mkdtempSync, readFileSync, readdirSync, rmSync } from "fs";
import { tmpdir } from "os";
import { join, resolve } from "path";
import { fileURLToPath } from "url";
import { dirname } from "path";

const __dirname = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(__dirname, "..");
const RENDERER_DIR = resolve(ROOT, "packages/codama-renderers-dart");
const CHECK_ONLY = process.argv.includes("--check");
const PROGRAM_FILTER = process.argv
  .find((argument) => argument.startsWith("--program="))
  ?.slice("--program=".length);

// Import the renderer + visit from codama-renderers-dart's built dist
const { renderVisitor } = await import(join(RENDERER_DIR, "dist/index.node.js"));
const { visit } = await import(join(RENDERER_DIR, "node_modules/@codama/visitors-core/dist/index.node.mjs"));
const {
  accountNode,
  arrayTypeNode,
  definedTypeLinkNode,
  definedTypeNode,
  enumEmptyVariantTypeNode,
  enumTypeNode,
  instructionArgumentNode,
  numberTypeNode,
  prefixedCountNode,
  structFieldTypeNode,
  structTypeNode,
} = await import(join(RENDERER_DIR, "node_modules/@codama/nodes/dist/index.node.mjs"));

// Stake instruction arguments carry a discriminated struct payload. Older
// IDL revisions linked these arguments under *Args names that shadowed the
// shared params types; js@v0.9.0 (Codama v1.8.0 format) links the params
// types directly. Both link names are mapped so the instruction arguments
// stay flattened into their parameter fields for either IDL revision.
const STAKE_ARGUMENT_TYPES = new Map([
  ["lockupArgs", "lockupParams"],
  ["lockupCheckedArgs", "lockupCheckedParams"],
  ["authorizeWithSeedArgs", "authorizeWithSeedParams"],
  ["authorizeCheckedWithSeedArgs", "authorizeCheckedWithSeedParams"],
  ["lockupParams", "lockupParams"],
  ["lockupCheckedParams", "lockupCheckedParams"],
  ["authorizeWithSeedParams", "authorizeWithSeedParams"],
  ["authorizeCheckedWithSeedParams", "authorizeCheckedWithSeedParams"],
]);

// Shank emits `Vec<crate::state::RelationshipEntry>` in the mpl-core IDL with
// the defined-type name collapsed to `"crate"`. The real type is the
// `RelationshipEntry` defined type, so rewrite the reference before rendering.
function prepareMplCoreRoot(root) {
  let rewritten = 0;
  const visit = (node) => {
    if (Array.isArray(node)) {
      node.forEach(visit);

      return;
    }
    if (node == null || typeof node !== "object") return;
    if (
      node.name === "relationships" &&
      JSON.stringify(node.type) === JSON.stringify({ vec: { defined: "crate" } })
    ) {
      node.type.vec.defined = "relationshipEntry";
      rewritten += 1;

      return;
    }
    Object.values(node).forEach(visit);
  };
  visit(root);

  if (rewritten !== 1) {
    throw new Error(
      `prepareMplCoreRoot: expected 1 relationships field, rewrote ${rewritten}`,
    );
  }

  return root;
}

// UpdateMetadataAccountV2 has both an `updateAuthority` account and an
// `UpdateMetadataAccountArgsV2.updateAuthority` argument. The upstream TS SDK
// renames the argument to `newUpdateAuthority`; mirror that so the generated
// Dart instruction signature does not collide.
function prepareMplTokenMetadataRoot(root) {
  let renamed = 0;
  const visit = (node) => {
    if (Array.isArray(node)) {
      node.forEach(visit);

      return;
    }
    if (node == null || typeof node !== "object") return;
    if (
      node.name === "updateAuthority" &&
      JSON.stringify(node.type) === JSON.stringify({ option: "publicKey" })
    ) {
      node.name = "newUpdateAuthority";
      renamed += 1;

      return;
    }
    Object.values(node).forEach(visit);
  };
  visit(root);

  // Exactly two fields match: UpdateMetadataAccountArgsV2 and the deprecated
  // UpdateMetadataAccountV1 args struct. Renaming both mirrors the upstream
  // TS SDK, which exposes `newUpdateAuthority` for both.
  if (renamed !== 2) {
    throw new Error(
      `prepareMplTokenMetadataRoot: expected 2 updateAuthority fields, renamed ${renamed}`,
    );
  }

  return root;
}

// Squads v4's MultisigSetConfigAuthorityArgs uses a `configAuthority` field
// while the instruction also has a `configAuthority` account. The upstream TS
// SDK renames the argument to `newConfigAuthority`; mirror that so the
// generated Dart instruction signature does not collide.
function prepareSquadsMultisigRoot(root) {
  let renamed = 0;
  const visit = (node, parentTypeName) => {
    if (Array.isArray(node)) {
      node.forEach((child) => visit(child, parentTypeName));

      return;
    }
    if (node == null || typeof node !== "object") return;
    if (
      node.name === "configAuthority" &&
      parentTypeName === "MultisigSetConfigAuthorityArgs"
    ) {
      node.name = "newConfigAuthority";
      renamed += 1;

      return;
    }
    const childParentTypeName =
      typeof node.name === "string" && node.type != null
        ? node.name
        : parentTypeName;
    Object.values(node).forEach((child) => visit(child, childParentTypeName));
  };
  visit(root, undefined);

  if (renamed !== 1) {
    throw new Error(
      `prepareSquadsMultisigRoot: expected 1 configAuthority field, renamed ${renamed}`,
    );
  }

  return root;
}

// Variant order is the wire discriminant in SAS program/src/state/schema.rs.
const SCHEMA_DATA_TYPE_VARIANTS = [
  "U8", "U16", "U32", "U64", "U128",
  "I8", "I16", "I32", "I64", "I128",
  "Bool", "Char", "String",
  "VecU8", "VecU16", "VecU32", "VecU64", "VecU128",
  "VecI8", "VecI16", "VecI32", "VecI64", "VecI128",
  "VecBool", "VecChar", "VecString",
];

function prepareSolanaAttestationServiceRoot(root) {
  if (root.kind !== "rootNode" || root.program?.name !== "solana_attestation_service") {
    throw new Error("Expected the Solana Attestation Service Codama IDL");
  }

  const { program } = root;
  // These empty structs exist solely to declare seeds. Never drop a real
  // account if upstream adds data to one of them.
  const pdaOnly = new Set(["schemaMint", "attestationMint", "eventAuthority", "sasAuthority"]);
  const dataAccounts = new Set(["attestation", "credential", "schema"]);
  const accounts = [];
  for (const account of program.accounts) {
    const { name, data, pda } = account;
    if (account.kind !== "accountNode" || data?.kind !== "structTypeNode" || !Array.isArray(data.fields)) {
      throw new Error(`Invalid SAS account struct: ${name}`);
    }
    if (pdaOnly.delete(name)) {
      if (
        data.fields.length !== 0 ||
        pda?.kind !== "pdaLinkNode" ||
        pda.name !== name ||
        !program.pdas.some((node) => node.kind === "pdaNode" && node.name === name)
      ) {
        throw new Error(`Expected an empty SAS PDA account: ${name}`);
      }
      continue;
    }
    if (
      !dataAccounts.delete(name) ||
      data.fields.length === 0 ||
      data.fields.some((field) => field.name === "discriminator")
    ) {
      throw new Error(`Unexpected SAS data account: ${name}`);
    }
    // The program writes the tag before the Rust struct.
    data.fields.unshift(structFieldTypeNode({ name: "discriminator", type: numberTypeNode("u8") }));
    accounts.push(account);
  }
  if (pdaOnly.size || dataAccounts.size) {
    throw new Error(`Missing SAS accounts: ${[...pdaOnly, ...dataAccounts].join(", ")}`);
  }

  for (const name of ["createSchema", "changeSchemaVersion"]) {
    const instruction = program.instructions.find((node) => node.name === name);
    const layouts = instruction?.arguments.filter((arg) => arg.name === "layout");
    const type = layouts?.[0]?.type;
    if (
      layouts?.length !== 1 ||
      type?.kind !== "sizePrefixTypeNode" ||
      type.type?.kind !== "bytesTypeNode" ||
      type.prefix?.kind !== "numberTypeNode" ||
      type.prefix.format !== "u32" ||
      type.prefix.endian !== "le"
    ) {
      throw new Error(`Expected u32-prefixed SAS layout bytes on ${name}`);
    }
    layouts[0].type = arrayTypeNode(
      definedTypeLinkNode("schemaDataType"),
      prefixedCountNode(type.prefix),
    );
  }

  // CloseAttestationEvent encodes the body after the eight-byte self-CPI tag.
  // Its first field already carries the event's own one-byte discriminator.
  const [event] = program.events;
  const tag = event?.discriminators?.[0];
  const kind = event?.data?.fields?.[0];
  if (
    program.events.length !== 1 ||
    event.name !== "closeAttestationEvent" ||
    event.discriminators?.length !== 1 ||
    tag?.offset !== 0 ||
    tag.constant?.value?.encoding !== "base16" ||
    tag.constant.value.data !== "e445a52e51cb9a1d" ||
    event.data?.kind !== "structTypeNode" ||
    kind?.name !== "discriminator" ||
    kind.type?.format !== "u8" ||
    program.definedTypes.length !== 0
  ) {
    throw new Error("Unexpected SAS event or defined types");
  }

  return {
    ...root,
    program: {
      ...program,
      // Match the program name previously normalized by nodes-from-anchor.
      name: "solanaAttestationService",
      accounts,
      // Keep the package's handwritten PDA helpers and AttestationServiceError.
      pdas: [],
      errors: [],
      definedTypes: [
        definedTypeNode({ name: event.name, type: event.data }),
        definedTypeNode({
          name: "schemaDataType",
          type: enumTypeNode(SCHEMA_DATA_TYPE_VARIANTS.map((name) => enumEmptyVariantTypeNode(name))),
        }),
      ],
    },
  };
}

function prepareStakeRoot(root) {
  // Upstream renamed the IDL program node from "solanaStakeInterface" to
  // "stake" when it moved to the Codama v1.8.0 format (js@v0.9.0). The
  // program name drives every rendered identifier and barrel file name, so
  // keep the previous name to avoid a wholesale generated-API rename with no
  // wire-format change.
  const program = { ...root.program, name: "solanaStakeInterface" };
  const originalTypes = program.definedTypes ?? [];
  const typesByName = new Map(originalTypes.map((node) => [node.name, node]));
  const discriminatorType = numberTypeNode("u32");

  // `epoch` and `unixTimestamp` are aliases the renderer needs, but the
  // Codama v1.8.0 IDL already declares them. Only synthesize the ones the IDL
  // is missing so older revisions keep working without producing a second
  // render map for the same generated path.
  const syntheticTypes = [
    ["epoch", numberTypeNode("u64")],
    ["unixTimestamp", numberTypeNode("i64")],
  ]
    .filter(([name]) => !typesByName.has(name))
    .map(([name, type]) => definedTypeNode({ name, type }));

  const definedTypes = [
    ...originalTypes.map((node) => {
      if (!["stakeState", "stakeStateV2"].includes(node.name)) {
        return node;
      }

      return { ...node, type: { ...node.type, size: discriminatorType } };
    }),
    ...syntheticTypes,
  ];

  const instructions = (program.instructions ?? [])
    .filter((node) => node.name !== "redelegate")
    .map((node) => ({
      ...node,
      optionalAccountStrategy: "omitted",
      arguments: node.arguments.flatMap((argument) => {
        if (argument.name === "discriminator") {
          return [{ ...argument, type: discriminatorType }];
        }

        const linkedName = argument.type.kind === "definedTypeLinkNode"
          ? argument.type.name
          : undefined;
        const replacementName = STAKE_ARGUMENT_TYPES.get(linkedName);
        if (replacementName == null) {
          return [argument];
        }

        const replacement = typesByName.get(replacementName);
        if (replacement?.type.kind !== "structTypeNode") {
          throw new Error(`Stake argument type ${replacementName} is not a struct`);
        }

        return replacement.type.fields.map((field) =>
          instructionArgumentNode({
            name: field.name,
            type: field.type,
            docs: field.docs,
          }),
        );
      }),
    }));

  // The IDL declares `stakeStateAccount` without a size, but the generated
  // output exposes `stakeStateAccountSize`, so the synthesized node is kept
  // and the IDL's own node replaced. Appending instead of replacing produced
  // two render maps for `accounts/stake_state_account.dart`.
  const stakeAccount = accountNode({
    name: "stakeStateAccount",
    size: 200,
    data: structTypeNode([
      structFieldTypeNode({
        name: "state",
        type: definedTypeLinkNode("stakeStateV2"),
      }),
    ]),
  });

  const accounts = [
    ...(program.accounts ?? []).filter(
      (node) => node.name !== "stakeStateAccount",
    ),
    stakeAccount,
  ];

  return {
    ...root,
    program: {
      ...program,
      accounts,
      definedTypes,
      instructions,
    },
  };
}

// Map: repo-name → { idlPath, outputDir, packageDir }
//
// Entries without `idlPath` read `.repos/solana-program/<repo>/idl.json`,
// which is a Codama-native root node. For Anchor/shank IDLs converted
// with @codama/nodes-from-anchor, `programName` keeps generated identifiers
// and barrel files stable across upstream regeneration.
const PROGRAMS = [
  { repo: "system",              pkg: "solana_kit_system" },
  { repo: "token",               pkg: "solana_kit_token" },
  { repo: "token-2022",          pkg: "solana_kit_token_2022" },
  { repo: "address-lookup-table", pkg: "solana_kit_address_lookup_table" },
  { repo: "memo",                pkg: "solana_kit_memo" },
  { repo: "compute-budget",       pkg: "solana_kit_compute_budget" },
  { repo: "stake",               pkg: "solana_kit_stake" },
  { repo: "loader-v3",           pkg: "solana_kit_loader" },
  {
    repo: "mpl-token-metadata",
    pkg: "solana_kit_mpl_token_metadata",
    idlPath: ".repos/metaplex-foundation/mpl-token-metadata/idls/token_metadata.json",
    programName: "mpl_token_metadata",
  },
  {
    repo: "mpl-core",
    pkg: "solana_kit_mpl_core",
    idlPath: ".repos/metaplex-foundation/mpl-core/idls/mpl_core.json",
    programName: "mpl_core",
  },
  {
    repo: "squads-multisig",
    pkg: "solana_kit_squads",
    idlPath: ".repos/Squads-Protocol/v4/sdk/multisig/idl/squads_multisig_program.json",
    programName: "squads_multisig",
  },
  {
    repo: "solana-attestation-service",
    pkg: "solana_kit_attestation_service",
    idlPath:
      ".repos/solana-foundation/solana-attestation-service/idl/solana_attestation_service.json",
  },
];

function directoriesEqual(left, right) {
  if (!existsSync(left) || !existsSync(right)) return false;

  const leftEntries = readdirSync(left, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));
  const rightEntries = readdirSync(right, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));

  if (leftEntries.length !== rightEntries.length) return false;

  return leftEntries.every((leftEntry, index) => {
    const rightEntry = rightEntries[index];

    if (leftEntry.name !== rightEntry.name || leftEntry.isDirectory() !== rightEntry.isDirectory()) return false;

    const leftPath = join(left, leftEntry.name);
    const rightPath = join(right, rightEntry.name);

    if (leftEntry.isDirectory()) return directoriesEqual(leftPath, rightPath);

    return readFileSync(leftPath).equals(readFileSync(rightPath));
  });
}

// The Token-2022 program walks the TLV extension region until it meets an
// `Uninitialized` header or runs out of bytes. A Codama `remainder` array
// consumes every trailing byte instead, so accounts allocated with unused space
// (including the two-byte multisig padding) either throw or report that padding
// as a spurious `Uninitialized` extension. Codama has no node for "stop at a
// discriminator", so the IDL's inner extension array is retargeted to a link
// and that link is backed by a hand-written codec in the package. The
// surrounding `remainderOption` and `hiddenPrefix` wrappers still come from the
// IDL, so the wire format is unchanged.
const TOKEN_2022_EXTENSIONS_LINK = "token2022Extensions";

const LINK_OVERRIDES = {
  "token-2022": {
    [TOKEN_2022_EXTENSIONS_LINK]: {
      path: "src/extensions.dart",
      type: "List<Extension>",
      encoder: "getExtensionsEncoder()",
      decoder: "getExtensionsDecoder()",
    },
  },
};

const EXPECTED_ASSOCIATED_TOKEN_PROGRAM_ADDRESS =
  "ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL";
const EXPECTED_ASSOCIATED_TOKEN_INSTRUCTIONS = [
  "createAssociatedToken",
  "createAssociatedTokenIdempotent",
  "recoverNestedAssociatedToken",
  "createAssociatedTokenWithArgs",
];
const EXPECTED_ASSOCIATED_TOKEN_PDAS = ["associatedToken"];
const EXPECTED_ASSOCIATED_TOKEN_ERRORS = ["invalidOwner"];
const EXPECTED_ASSOCIATED_TOKEN_DEFINED_TYPES = ["createMode"];

// Token and Token-2022 IDLs bundle `associatedToken` in `additionalPrograms`,
// while Dart exposes the canonical handwritten `solana_kit_associated_token_account`
// package (re-exported by both `solana_kit_token` and `solana_kit_token_2022`).
// Assert the bundled secondary program's exact identity and surface so any
// unexpected additional program or new ATA instruction fails generation loudly,
// then omit it before rendering.
function omitCanonicalAssociatedTokenProgram(root, label) {
  const additionalPrograms = root.additionalPrograms ?? [];
  if (additionalPrograms.length !== 1) {
    throw new Error(
      `${label}: expected 1 additionalProgram (associatedToken), found ${additionalPrograms.length}`,
    );
  }

  const [associatedToken] = additionalPrograms;
  if (
    associatedToken?.kind !== "programNode" ||
    associatedToken.name !== "associatedToken" ||
    associatedToken.publicKey !== EXPECTED_ASSOCIATED_TOKEN_PROGRAM_ADDRESS
  ) {
    throw new Error(
      `${label}: unexpected additionalProgram ${associatedToken?.name}@${associatedToken?.publicKey}`,
    );
  }

  const accounts = (associatedToken.accounts ?? []).map((node) => node.name);
  if (accounts.length !== 0) {
    throw new Error(
      `${label}: unexpected associatedToken accounts: ${accounts.join(", ")}`,
    );
  }

  const assertNames = (field, actual, expected) => {
    if (
      actual.length !== expected.length ||
      actual.some((name, index) => name !== expected[index])
    ) {
      throw new Error(
        `${label}: unexpected associatedToken ${field}: [${actual.join(", ")}] (expected [${expected.join(", ")}])`,
      );
    }
  };

  assertNames(
    "instructions",
    (associatedToken.instructions ?? []).map((node) => node.name),
    EXPECTED_ASSOCIATED_TOKEN_INSTRUCTIONS,
  );
  assertNames(
    "pdas",
    (associatedToken.pdas ?? []).map((node) => node.name),
    EXPECTED_ASSOCIATED_TOKEN_PDAS,
  );
  assertNames(
    "errors",
    (associatedToken.errors ?? []).map((node) => node.name),
    EXPECTED_ASSOCIATED_TOKEN_ERRORS,
  );
  assertNames(
    "definedTypes",
    (associatedToken.definedTypes ?? []).map((node) => node.name),
    EXPECTED_ASSOCIATED_TOKEN_DEFINED_TYPES,
  );

  return {
    ...root,
    additionalPrograms: [],
  };
}

function prepareTokenRoot(root) {
  return omitCanonicalAssociatedTokenProgram(root, "prepareTokenRoot");
}

// Retarget each account's TLV extension region at the hand-written link.
//
// The region is `remainderOption(hiddenPrefix(array(extension, remainder)))`;
// only the innermost array is replaced, so the option and hidden-prefix
// wrappers keep coming from the IDL and the wire format is unchanged.
function prepareToken2022Root(root) {
  const preparedRoot = omitCanonicalAssociatedTokenProgram(
    root,
    "prepareToken2022Root",
  );
  let rewritten = 0;
  const visit = (node) => {
    if (Array.isArray(node)) {
      node.forEach(visit);

      return;
    }
    if (node == null || typeof node !== "object") return;
    if (
      node.kind === "hiddenPrefixTypeNode" &&
      node.type?.kind === "arrayTypeNode" &&
      node.type.count?.kind === "remainderCountNode" &&
      node.type.item?.kind === "definedTypeLinkNode" &&
      node.type.item.name === "extension"
    ) {
      node.type = { kind: "definedTypeLinkNode", name: TOKEN_2022_EXTENSIONS_LINK };
      rewritten += 1;

      return;
    }
    Object.values(node).forEach(visit);
  };
  visit(preparedRoot);

  if (rewritten !== 2) {
    throw new Error(
      `prepareToken2022Root: expected 2 extension regions, rewrote ${rewritten}`,
    );
  }

  return preparedRoot;
}

for (const { repo, pkg, idlPath: idlPathOverride, programName } of PROGRAMS) {
  if (PROGRAM_FILTER != null && repo !== PROGRAM_FILTER) {
    continue;
  }

  const idlPath = join(ROOT, idlPathOverride ?? `.repos/solana-program/${repo}/idl.json`);
  const pkgDir = join(ROOT, "packages", pkg);
  const outDir = join(pkgDir, "lib/src/generated");

  if (!existsSync(idlPath)) {
    console.error(`SKIP: IDL not found: ${idlPath}`);
    continue;
  }

  if (!existsSync(pkgDir)) {
    console.error(`SKIP: Package not found: ${pkgDir}`);
    continue;
  }

  console.log(`Generating ${pkg} from ${repo}...`);
  const idlJson = JSON.parse(readFileSync(idlPath, "utf-8"));

  // Always render inside an isolated temporary directory whose path preserves
  // `<pkg>/lib/src/generated` so `linkOverrides` resolves relative imports and
  // `dart format` uses identical settings in both write and `--check` modes.
  const stageDirectory = mkdtempSync(join(tmpdir(), "solana-kit-program-generation-"));
  const renderDir = join(stageDirectory, pkg, "lib/src/generated");

  try {
    // Preparing the root runs the repository's IDL assertions, so it belongs
    // inside the guard: a drifted IDL must fail this program rather than abort
    // the whole run before other programs are generated.
    let root;

    if (repo === "solana-attestation-service") {
      root = prepareSolanaAttestationServiceRoot(idlJson);
    } else if (idlJson.kind === "rootNode") {
      root = repo === "stake"
        ? prepareStakeRoot(idlJson)
        : repo === "token"
          ? prepareTokenRoot(idlJson)
          : repo === "token-2022"
            ? prepareToken2022Root(idlJson)
            : idlJson;
    } else {
      // Anchor/shank-format IDL: pin the renderer-facing program name, then
      // convert with @codama/nodes-from-anchor.
      const { rootNodeFromAnchor } = await import(
        join(RENDERER_DIR, "node_modules/@codama/nodes-from-anchor/dist/index.node.mjs")
      );

      if (programName != null) {
        idlJson.name = programName;
      }

      if (repo === "mpl-core") {
        const fixed = prepareMplCoreRoot(idlJson);
        root = rootNodeFromAnchor(fixed);
      } else if (repo === "mpl-token-metadata") {
        const fixed = prepareMplTokenMetadataRoot(idlJson);
        root = rootNodeFromAnchor(fixed);
      } else if (repo === "squads-multisig") {
        const fixed = prepareSquadsMultisigRoot(idlJson);
        root = rootNodeFromAnchor(fixed);
      } else {
        root = rootNodeFromAnchor(idlJson);
      }
    }

    visit(root, renderVisitor(renderDir, {
      formatCode: true,
      deleteFolderBeforeRendering: true,
      linkOverrides: LINK_OVERRIDES[repo],
    }));

    if (CHECK_ONLY && !directoriesEqual(renderDir, outDir)) {
      console.error(`  ✗ ${pkg} generated output differs from ${outDir}`);
      process.exitCode = 1;
    } else if (CHECK_ONLY) {
      console.log(`  ✓ ${pkg} generated output is current`);
    } else {
      rmSync(outDir, { recursive: true, force: true });
      cpSync(renderDir, outDir, { recursive: true });
      console.log(`  ✓ ${pkg} generated to ${outDir}`);
    }
  } catch (error) {

    console.error(`  ✗ ${pkg} FAILED: ${error.message}`);

    if (error.stack) console.error(error.stack.split("\n").slice(0, 5).join("\n"));
    process.exitCode = 1;
  } finally {
    rmSync(stageDirectory, { recursive: true, force: true });
  }
}

console.log("Done.");
