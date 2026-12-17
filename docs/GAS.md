# Gas and storage notes

- Recipients are stored in one dynamic array plus two mappings.
- `setShares` rewrites every entry, so cost grows with the old and new list length.
- Each `split` performs one external call per recipient; keep the list under ten for predictable cost.
- `previewSplit` is a view function and costs nothing outside a simulation.
- Empty payouts are skipped, which saves a call when a share rounds to zero.
- Rounding dust is forwarded with the first recipient's transfer.
- The reentrancy guard adds two storage writes per split.
- `shareOf` and `recipientCount` read a single slot each.
- Storing shares as `uint256` keeps reads simple; values above 10,000 are rejected by the total check.
- A future version could cache the recipient list in memory before the payout loop.
