# fluxrig: a card sale settled in Nano (XNO)

A [fluxrig](https://github.com/jaab-tech/fluxrig) scenario that confirms a card terminal's sale on the operator's own Nano account. The flow is built only from fluxrig's existing gears, as proposed in [jaab-tech/fluxrig#59](https://github.com/jaab-tech/fluxrig/issues/59):

1. `codec_iso8583` decodes the 0200.
2. A `bento` gear works out the sale's price in raw and checks for it on the operator's Nano node:
   - price = amount in minor units × the operator's quote, in micro-XNO, × 10^24 + the STAN;
   - the STAN makes every sale's amount unique;
   - the gear asks the node, with its `http` processor, whether a send block of exactly that amount is receivable on the operator's account.
3. The terminal gets its 0210:
   - `00` when the exact amount is waiting, with the start of the block hash as the approval code;
   - `05` when it is not;
   - `91` when the node cannot be asked.

The operator sets three values:
- the quote, `NANO_MICRO_XNO_PER_MINOR`;
- the account, `NANO_ACCOUNT`;
- the node, `NANO_RPC_URL`, which can be the operator's own node or a public RPC node.

In the example, a second Rack (`rack-node`) plays the Nano node with a fixed set of receivable blocks.

## Files

They use fluxrig's own layout, so they drop into a fluxrig checkout unchanged:

- `examples/scenarios/nano_settlement.yaml`: the scenario.
- `test/robot/suites/nano_settlement/`: a Robot Framework suite in the style of `billpay_rtp`, with four cases:
  - a sale paid with the exact amount gets `00`;
  - a sale paid 1 raw short gets `05`;
  - a second sale of the same price, with another STAN, gets `05`, so one payment cannot confirm two sales;
  - with the node stopped, a sale gets `91`.

## Run it

```bash
git clone https://github.com/jaab-tech/fluxrig.git && cd fluxrig
cp -r /path/to/this/repo/examples /path/to/this/repo/test .
make build-bin
cd test/robot && ./run.sh suites/nano_settlement
```

Result against fluxrig `main` on 2026-12-22 (macOS, Go 1.27.5): **4 tests, 4 passed**. The `billpay_rtp` suite passed on the same build. As a check, the default quote was changed so the price no longer matched the waiting block: only the exact-amount case then failed.

## License

Apache-2.0, like fluxrig. The two Rack configs and the Mixer config are copied from fluxrig's `billpay_rtp` suite, with the Rack names changed.
