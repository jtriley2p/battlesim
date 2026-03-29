// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity 0.8.34;

import {Script, console2} from "lib/forge-std/src/Script.sol";
import {ERC20} from "lib/solmate/src/tokens/ERC20.sol";
import {UniswapV2Factory} from "script/mock/UniswapV2Factory.sol";
import {UniswapV2Pair} from "script/mock/UniswapV2Pair.sol";

import {SystemController, TokenDeployment, Transfer} from "src/SystemController.sol";
import {Cashout} from "src/Cashout.sol";
import {RealToken} from "src/RealToken.sol";

contract DeployBattleSim is Script {
    // bc i thought "what could be even worse than deploying secrets from .env?"
    uint256 internal adminPk = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
    address internal admin = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
    address internal trader0 = 0x70997970C51812dc3A010C7d01b50e0d17dc79C8;
    address internal trader1 = 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC;
    address internal lp0 = 0x90F79bf6EB2c4f870365E785982E1f101E93b906;
    address internal lp1 = 0x15d34AAf54267DB7D7c367839AAf71A00a2C6A65;
    address internal arbitrageur = 0x9965507D1a55bcC2695C58ba16FB37d819B0A4dc;

    SystemController internal systemController;
    Cashout internal cashout;
    ERC20[] internal dummyTokens;
    UniswapV2Factory internal factory;
    UniswapV2Pair[3] internal pairs;

    uint256 internal prizePool = 1_000_000e18;
    RealToken internal usdc;

    /// @notice Deploys the protocol and initiates the battlechain deployment.
    function run() public {
        vm.startBroadcast(adminPk);

        // -----------------------------------------------------------------------------------------
        // Transaction 01:
        //
        // This shouldn't really be happening here in practice. In practice, the admin should bridge
        // whatever asset goes in the prize pool from their home chain instead of creating a new
        // token to use.
        _thisShouldHappenBeforeRealBattleChainSetup();

        // -----------------------------------------------------------------------------------------
        // Transaction 02:
        //
        // We deploy the system controller. This handles creation and administration of the deployed
        // dummy tokens as well as the cashout system so users can cash out dummy tokens for the
        // real token.
        systemController = new SystemController();

        // -----------------------------------------------------------------------------------------
        // Transaction 03:
        //
        // Transfer the real token to the system controller.
        require(usdc.transfer(address(systemController), prizePool));

        // -----------------------------------------------------------------------------------------
        // Transaction 04:
        //
        // We construct a collection of tokens to deploy, then initiate the system controller, which
        // then handles the cashout deployment and dummy token deployments.
        //
        // | NOTE: Token names are autoprefixed w "Dummy " and symbols with "DUM_".
        // | This means ("AToken", "AT") -> ("Dummy AToken", "DUM_AT")
        //
        // Internal steps taken in `systemController.initiate`:
        //
        // - Deploy Cashout.
        // - Deploy AToken at supply 1m.
        // - Transfer 500k AToken to lp0.
        // - Transfer 500k AToken to lp1.
        // - Deploy BToken at supply 1m.
        // - Transfer 500k BToken to lp0.
        // - Transfer 500k BToken to lp1.
        // - Deploy CToken at supply 1m.
        // - Transfer 500k CToken to lp0.
        // - Transfer 500k CToken to lp1.
        // - Transfer USDC to Cashout.
        // - Initiate Cashout.
        //     - Store USDC as the real (cashout) token.
        //     - Store AToken as a dummy token.
        //     - Store BToken as a dummy token.
        //     - Store CToken as a dummy token.
        //     - Compute total prize pool & total 
        TokenDeployment[] memory tokenDeployments = new TokenDeployment[](3);

        tokenDeployments[0] = TokenDeployment({
            name: "AToken",
            symbol: "AT",
            decimals: 18,
            supply: 1_000_000e18,
            transfers: new Transfer[](2)
        });
        tokenDeployments[0].transfers[0] = Transfer({receiver: lp0, amount: 500_000e18});
        tokenDeployments[0].transfers[1] = Transfer({receiver: lp1, amount: 500_000e18});

        tokenDeployments[1] = TokenDeployment({
            name: "BToken",
            symbol: "BT",
            decimals: 18,
            supply: 1_000_000e18,
            transfers: new Transfer[](2)
        });
        tokenDeployments[1].transfers[0] = Transfer({receiver: lp0, amount: 500_000e18});
        tokenDeployments[1].transfers[1] = Transfer({receiver: lp1, amount: 500_000e18});

        tokenDeployments[2] = TokenDeployment({
            name: "CToken",
            symbol: "CT",
            decimals: 18,
            supply: 1_000_000e18,
            transfers: new Transfer[](2)
        });
        tokenDeployments[2].transfers[0] = Transfer({receiver: lp0, amount: 500_000e18});
        tokenDeployments[2].transfers[1] = Transfer({receiver: lp1, amount: 500_000e18});

        (cashout, dummyTokens) = systemController.initiate(usdc, tokenDeployments);

        // -----------------------------------------------------------------------------------------
        // Transaction 05:
        //
        // From here we deploy our protocol contracts (in this example, uniswap v2 mock contracts).
        //
        // Deploy the factory.
        factory = new UniswapV2Factory(admin);

        // -----------------------------------------------------------------------------------------
        // Transaction 06:
        //
        // Deploy the (AToken, BToken) pair.
        pairs[0] = UniswapV2Pair(factory.createPair(
            address(dummyTokens[0]),
            address(dummyTokens[1])
        ));

        // -----------------------------------------------------------------------------------------
        // Transaction 07:
        //
        // Deploy the (BToken, CToken) pair.
        pairs[1] = UniswapV2Pair(factory.createPair(
            address(dummyTokens[1]),
            address(dummyTokens[2])
        ));

        // -----------------------------------------------------------------------------------------
        // Transaction 08:
        //
        // Deploy the (AToken, CToken) pair.
        pairs[2] = UniswapV2Pair(factory.createPair(
            address(dummyTokens[2]),
            address(dummyTokens[0])
        ));

        // -----------------------------------------------------------------------------------------
        // Transaction 09:
        //
        // Add all in-protocol addresses to the system controller.
        //
        // For our case, we're adding the uniswap factory and pairs and all agents interacting with
        // the protocol.
        //
        // For this example, we wont be using these agent addresses, but in a live-fire environment,
        // the deploying team would manage the agent addresses, running some kind of simple,
        // continuous system to create a myriad of protocol states for attackers to try and expoit.
        address[] memory inProtocol = new address[](10);
        inProtocol[0] = admin;
        inProtocol[1] = trader0;
        inProtocol[2] = trader1;
        inProtocol[3] = lp0;
        inProtocol[4] = lp1;
        inProtocol[5] = arbitrageur;
        inProtocol[6] = address(factory);
        inProtocol[7] = address(pairs[0]);
        inProtocol[8] = address(pairs[1]);
        inProtocol[9] = address(pairs[2]);

        systemController.addInProtocol(dummyTokens, inProtocol);

        _logResults();

        vm.stopBroadcast();
    }

    /// @notice Logs all the relevant variables.
    function _logResults() internal view {
        string memory divider = "// -----------------------------------------------------------------------------------------";

        console2.log(divider);
        console2.log("// System Addresses:");
        console2.log("\n");
        console2.log("Admin");
        console2.log(admin);
        console2.log("\n");
        console2.log("SystemController");
        console2.log(address(systemController));
        console2.log("\n");
        console2.log("Cashout");
        console2.log(address(cashout));
        console2.log("\n");
        console2.log("Real Token (USDC)");
        console2.log(address(usdc));
        console2.log("\n");
        console2.log("Prize Pool");
        console2.log(prizePool);
        console2.log("\n");
        console2.log("\n");

        console2.log(divider);
        console2.log("// Agent Addresses:");
        console2.log("\n");
        console2.log("Trader0");
        console2.log(trader0);
        console2.log("\n");
        console2.log("Trader1");
        console2.log(trader1);
        console2.log("\n");
        console2.log("LP0");
        console2.log(lp0);
        console2.log("\n");
        console2.log("LP1");
        console2.log(lp1);
        console2.log("\n");
        console2.log("Arbitrageur");
        console2.log(arbitrageur);
        console2.log("\n");

        for (uint256 i; i < dummyTokens.length; i++) {
            console2.log(string.concat(dummyTokens[i].name(), ""));
            console2.log(address(dummyTokens[i]));
            console2.log("\n");
        }
        console2.log("\n");

        console2.log(divider);
        console2.log("// Protocol Addresses:");
        console2.log("\n");
        console2.log("UniswapV2Factory");
        console2.log(address(factory));
        console2.log("\n");
        console2.log("UniswapV2Pair (DUM_AT, DUM_BT)");
        console2.log(address(pairs[0]));
        console2.log("\n");
        console2.log("UniswapV2Pair (DUM_BT, DUM_CT)");
        console2.log(address(pairs[1]));
        console2.log("\n");
        console2.log("UniswapV2Pair (DUM_AT, DUM_CT)");
        console2.log(address(pairs[2]));
        console2.log("\n");
    }

    /// @dev I'm putting the "real token" deployment here bc in the realistic scenario, the "real"
    /// token is just USDC or WETH or whatever the team bridged over to the battle chain.
    function _thisShouldHappenBeforeRealBattleChainSetup() internal {
        usdc = new RealToken(prizePool);
    }
}
