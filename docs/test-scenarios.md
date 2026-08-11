# Test scenarios

The public test set covers both nominal behavior and key torque-limiting boundaries.

| Scenario | Vehicle speed (km/h) | SOC (%) | Torque request (Nm) | Expected limit (Nm) | Expected command (Nm) | Verification purpose |
|---|---:|---:|---:|---:|---:|---|
| NominalLimit | 20 | 70 | 100 | 85 | 85 | The request is clipped by the calibrated map limit. |
| RequestBelowLimit | 20 | 70 | 60 | 85 | 60 | A valid request below the limit passes through unchanged. |
| LowSocLimit | 20 | 10 | 100 | 30 | 30 | Low SOC reduces the available torque. |
| HighSpeedLimit | 100 | 70 | 100 | 58 | 58 | High vehicle speed reduces the available torque. |
| HighSocHighRequest | 20 | 100 | 120 | 105 | 105 | A high request is limited even under favorable SOC. |

The executable assertions are in [`scripts/run_all_scenarios.m`](../scripts/run_all_scenarios.m).
