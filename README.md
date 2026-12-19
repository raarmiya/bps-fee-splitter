# bps-fee-splitter

Basis point fee splitter for incoming ether. Shares live in a storage mapping and
must total 10,000 bps before `split()` pays each recipient in one pass.

```sh
solc --bin --abi src/FeeSplitter.sol
python3 scripts/check_abi.py
```

Call `shares()` to read the current allocation and `previewSplit(amount)` to see
payouts before sending value. Rounding dust from integer division is forwarded
to the first recipient.
