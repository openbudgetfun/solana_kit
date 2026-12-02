---
"solana_kit_instruction_plans": minor
---

# Collect signers from an instruction plan

`getSignersFromInstructionPlan` walks an instruction plan and returns the deduplicated transaction signers attached to its instructions. Message packer plans are skipped, because those instructions do not exist until a transaction message is packed, and the packer is not invoked. The helper lives in `solana_kit_instruction_plans`, next to `InstructionPlan`, so `solana_kit_signers` does not take a dependency back on instruction plans.
