# Vesting Vault

A Clarity smart contract for managing token vesting schedules with timelock and cliff period functionality.

## Overview

Vesting Vault enables secure, time-based token distribution with customizable vesting schedules. Perfect for employee compensation, investor lockups, and team token allocations where gradual release is essential.

## Features

- **Cliff Period Protection**: Tokens remain locked until a specified cliff duration passes
- **Linear Vesting**: After the cliff, tokens vest linearly over the vesting duration
- **Multiple Schedules**: Beneficiaries can have up to 50 concurrent vesting schedules
- **Revocable Vesting**: Optional revocation for scenarios like early employee departure
- **Block-Height Based**: Uses Stacks block height for deterministic timing
- **Granular Control**: Calculate releasable amounts at any point in time

## Use Cases

- Employee stock option plans (ESOPs)
- Advisor and consultant token compensation
- Investor token lockups with gradual release
- Team member rewards distribution
- Preventing market manipulation through controlled token release

## Contract Functions

### Public Functions

#### `create-vesting-schedule`
Creates a new vesting schedule for a beneficiary.

**Parameters:**
- `beneficiary` (principal): Address receiving the vested tokens
- `total-amount` (uint): Total tokens to vest
- `cliff-duration` (uint): Blocks before any tokens vest
- `vesting-duration` (uint): Total blocks over which tokens vest
- `revocable` (bool): Whether the schedule can be revoked

**Returns:** Schedule ID (uint)

**Restrictions:** Only contract owner

#### `release-tokens`
Allows beneficiaries to claim their vested tokens.

**Parameters:**
- `schedule-id` (uint): The vesting schedule identifier

**Returns:** Amount of tokens released (uint)

**Restrictions:** Only beneficiary, after cliff period

#### `revoke-schedule`
Revokes a vesting schedule (if revocable).

**Parameters:**
- `schedule-id` (uint): The vesting schedule to revoke

**Returns:** Success boolean

**Restrictions:** Only contract owner, only revocable schedules

### Read-Only Functions

#### `get-vesting-schedule`
Retrieves complete details of a vesting schedule.

**Parameters:**
- `schedule-id` (uint)

**Returns:** Schedule object with all properties

#### `get-releasable-amount`
Calculates how many tokens are currently claimable.

**Parameters:**
- `schedule-id` (uint)

**Returns:** Releasable token amount (uint)

#### `get-beneficiary-vaults`
Lists all vesting schedule IDs for a beneficiary.

**Parameters:**
- `beneficiary` (principal)

**Returns:** List of schedule IDs

## Vesting Calculation

The contract uses linear vesting:

1. **Before Cliff**: 0 tokens vested
2. **After Cliff, Before End**: `(total_amount × elapsed_blocks) ÷ vesting_duration`
3. **After Vesting Period**: All tokens fully vested

**Example:**
- Total: 10,000 tokens
- Cliff: 1,000 blocks (~1 week)
- Vesting: 10,000 blocks (~10 weeks)
- At block 5,000: 5,000 tokens vested (50%)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not contract owner |
| u101 | err-not-found | Schedule ID doesn't exist |
| u102 | err-already-exists | Schedule already revoked |
| u103 | err-cliff-not-reached | Cliff period hasn't passed |
| u104 | err-no-tokens-available | No tokens to release |
| u105 | err-invalid-parameters | Invalid input parameters |
| u106 | err-unauthorized | Unauthorized action |

## Security Considerations

- **Owner Control**: Only the contract deployer can create and revoke schedules
- **Beneficiary Privacy**: Each beneficiary controls their own token releases
- **Immutable Schedules**: Non-revocable schedules cannot be altered once created
- **Precision**: Integer division may result in minor rounding; final vesting ensures full amount

## Example Usage

```clarity
;; Create a 4-year vesting schedule with 1-year cliff
(contract-call? .vesting-vault create-vesting-schedule
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1000000  ;; 1M tokens
    u52560    ;; 1 year cliff (assuming ~1 block/10min)
    u210240   ;; 4 year vesting
    true      ;; revocable
)

;; Check releasable amount
(contract-call? .vesting-vault get-releasable-amount u0)

;; Release vested tokens
(contract-call? .vesting-vault release-tokens u0)
```

## License

MIT License - feel free to use and modify for your projects.

## Contributing

Contributions welcome! Please ensure all changes maintain the 100-line contract constraint and include appropriate test coverage.