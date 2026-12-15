# Deployment checklist

- [ ] Compile with solc 0.8.20 or newer and confirm `--bin --abi` produce output.
- [ ] Run `python3 scripts/check_abi.py` and fix any reported problem.
- [ ] Pick an owner address that can sign share updates.
- [ ] Deploy with that owner as the constructor argument.
- [ ] Call `setShares` with the final recipient list and confirm the total is 10,000 bps.
- [ ] Read `shares()` back and compare against the intended allocation.
- [ ] Send a small test amount through `split()` and confirm each payout lands.
- [ ] Verify `previewSplit` matches the observed transfers for the test amount.
- [ ] Record the deployed address, compiler version, and owner in the release notes.

## Operational notes

- Keep recipient lists short; each split performs one call per recipient.
- Share updates replace the whole list, so prepare the new array before sending.
- The first recipient receives rounding dust, which is at most `recipients - 1` wei.
- Transfer ownership only after the new owner confirms control of the key.
