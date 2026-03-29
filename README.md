# BattleSim

A lightweight battlechain simluation orchestrator.

The princple is to allow protocols to deploy complex protocols with many tokens where "dummy tokens"
can be cashed out for real tokens in the prize pool. If a dex team wants to test 10 tokens + pairs,
instead of breaking out the tokens of the prize pool into 10 liquid tokens, the dex team creates 10
dummy tokens, then writes out initial deployment amounts & payouts are proportional to the tokens
taken.

## Architecture

```mermaid
flowchart LR
    SystemController -->|owns| Cashout
    SystemController -->|owns| DummyTokenA
    SystemController -->|owns| DummyTokenB
    SystemController -->|owns| DummyTokenC
    SystemController -->|owns| DummyTokenD

    DummyTokenA -->|cashout| Cashout
    DummyTokenB -->|cashout| Cashout
    DummyTokenC -->|cashout| Cashout
    DummyTokenD -->|cashout| Cashout

    Cashout -->|pays out| USDC
```

### RealToken

Prize pool ERC20. In prod this is a bridged coin like USDC or WETH.

### SystemController

The core orchestrator, owned by the protocol team. It:

1. Deploys [`Cashout`](#cashout).
2. Deploying N [`DummyToken`](#dummytoken) instances with configurable name, symbol, decimals, supply, and initial
   balance distributions.
3. Transferring the real token prize pool into [`Cashout`](#cashout) and initiating it.
4. Managing which addresses are "in-protocol" across all dummy tokens.

It accepts a `TokenDeployment[]` array describing each dummy token and its initial `Transfer[]`
distributions. Names and symbols are auto-prefixed with `"Dummy "` / `"DUM_"`.

### DummyToken

ERC20 which may be transferred freely by any address marked as in-protocol.

Any addresses out-of-protocol must transfer only to the [`Cashout`](#cashout) system to redeem real
coins.

### Cashout

Holds the real token's prize pool.

On initiation it records the total prize pool and the aggregate supply of all dummy tokens. When a
user calls `cashout(receiver, dummyToken)`, it pulls their full dummy token balance and pays out:

```solidity
payout = (dummyTokenBalance * prizePool) / totalDummyTokensSupply
```

### DeployBattleSim (Script)

A Foundry script that stands up the full system on a local anvil chain using hardcoded Anvil keys.
It:

1. Mints 1M real tokens (standing in for a bridged asset).
2. Deploys the `SystemController`.
3. Transfers the prize pool to the controller.
4. Initiates the system with 3 dummy tokens (A, B, C), each at 1M supply, split 50/50 between
   two LP addresses.
5. Deploys mock UniswapV2 factory + 3 pairs (A/B, B/C, A/C).
6. Registers protocol addresses (admin, traders, LPs, arbitrageur, factory, pairs) as in-protocol.
7. Logs all deployed addresses.

### Uniswap Mocks

`UniswapV2Pair`, used only to give the deploy script something to point at. They have no swap logic.

`UniswapV2Factory`, used to deploy the pairs.

## Usage

Try it on a local anvil devnet (there may be bugs).

```bash
# terminal 0
anvil
```

```bash
# terminal 1
forge script script/DeployBattleSim.s.sol:DeployBattleSim
```
