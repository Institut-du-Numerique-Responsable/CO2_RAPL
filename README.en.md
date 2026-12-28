<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Institut-du-Numerique-Responsable/.github/main/profile/assets/inr-logo-horizontal-blanc.svg">
    <img src="https://raw.githubusercontent.com/Institut-du-Numerique-Responsable/.github/main/profile/assets/inr-logo-horizontal-couleur.svg" alt="Institut du Numérique Responsable" width="300">
  </picture>
</p>

🇫🇷 [Lire en français](README.md)

# CO2_RAPL: estimate the carbon footprint of a CPU on Linux

This Bash script continuously displays the electrical power drawn by the CPU of a Linux machine and the associated CO2 equivalent (CO2e) emissions. It reads the RAPL energy counters built into the CPU: no wattmeter, no agent to install.

**[Project page](https://institut-du-numerique-responsable.github.io/CO2_RAPL/en/)**: short introduction and frequently asked questions.

It measures **the CPU, not the whole server**. Read the [limitations](#limitations) before you use its figures.

## Quick start

```bash
git clone https://github.com/Institut-du-Numerique-Responsable/CO2_RAPL.git
cd CO2_RAPL
sudo ./co2_rapl.sh
```

The script prints one line per second, in French. `Ctrl+C` stops it.

```
⚡ Consommation CPU : 15.2340 W | 🌍 CO2e estimé : 173.4983 µg/s
⚡ Consommation CPU : 18.5670 W | 🌍 CO2e estimé : 211.4575 µg/s
```

## RAPL in brief

RAPL (*Running Average Power Limit*) is an interface that Intel introduced with its Sandy Bridge CPUs in 2011. It does two things: cap the power of the CPU and count the energy it consumes. AMD has offered a similar interface since the Zen architecture, in 2017.

The Linux kernel exposes these counters as files, through the [powercap](https://www.kernel.org/doc/html/latest/power/powercap/powercap.html) framework:

| File in `/sys/class/powercap/intel-rapl:0/` | Content |
|---|---|
| `name` | Name of the measured zone, for example `package-0` |
| `energy_uj` | Cumulative energy, in microjoules |
| `max_energy_range_uj` | Maximum value of the counter before it returns to zero |

RAPL divides the machine into domains:

| Domain | What it covers | Read by this script |
|---|---|---|
| `package` | A whole CPU, including `core` and `uncore` | Yes, for each CPU |
| `core` | The cores | No, already included in `package` |
| `uncore` | Some CPU components outside the cores | No, already included in `package` |
| `dram` | The main memory, on some models | No |
| `psys` | The platform, on some machines; its content varies | No |

### From the counter to CO2e

RAPL gives energy, not power. The script reads the counter twice and divides the difference by the elapsed time:

```
Power (W)         = energy consumed (J) ÷ duration (s)
Emissions (µg/s)  = power (W) × emission factor (kg/kWh) ÷ 3600 × 1,000,000
```

Example: a CPU drawing 15.234 W with a factor of 0.041 kg CO2e/kWh emits about 173.5 µg of CO2e per second.

The counter returns to zero after reaching its maximum, within about sixty seconds under heavy load according to Intel. The script corrects this overflow.

## Why this approach is relevant

- **It relies on the counters of the CPU.** According to [Raffin and Trystram (2024)](https://arxiv.org/abs/2401.15985), RAPL is more accurate than statistical estimation models.
- **It tracks real consumption well.** [Khan et al. (2018)](https://doi.org/10.1145/3177754) measured a correlation of 0.99 between RAPL and the wall socket, on a Haswell machine and with a memory benchmark. [Jay et al. (2023)](https://doi.org/10.1109/CCGrid57682.2023.00020) find about 0.95 between several software tools and an external wattmeter.
- **It costs little.** Khan et al. consider the effect of RAPL readings on performance negligible. You buy no hardware.
- **It responds fast.** Within a second you see the effect of a setting, a query or a new version of your code.

RAPL is therefore suited to **comparing**: two versions of a program on the same machine, with the same workload, or a server before and after tuning.

## Limitations

**The scope is the CPU alone.** The script does not count the main memory, the disks, the dedicated graphics card, the network, the fans or the losses of the power supply. It also ignores data centre cooling. The real total is higher.

**No fixed coefficient closes the gap.** Jay et al. observe a significant and variable difference between software tools and the wattmeter. To find out what a server consumes, measure it at the socket or with a metered power supply.

**Manufacturing is not counted.** Material extraction, production, transport and end of life of the hardware require a life cycle assessment. CO2e also says nothing about the water consumed or the resources depleted.

**The emission factor is a national annual average.** The carbon intensity of electricity changes from one hour to the next. The result is an order of magnitude, and the four decimals displayed do not reflect its accuracy.

**RAPL measures the machine, not a program.** Everything running at the same time is included in the figure. Measure the idle machine first, then repeat your tests.

**Access depends on the hardware.** Many virtual machines and cloud offers do not expose these counters. Their accuracy varies with the CPU generation, and Intel's security filtering, when active, adds noise to the measurements.

| Your need | Is RAPL suitable? |
|---|---|
| Compare two versions of some code on the same machine | Yes |
| Track how the load of a CPU changes | Yes |
| Find out the total consumption of a server | No, use a wattmeter |
| Compare two different machines | With caution, the scope may vary |
| Establish the carbon footprint of a digital service | No, it is only one input |

## Requirements

- Linux on a physical machine
- Intel CPU (Sandy Bridge or later) or AMD Zen CPU, supported by your kernel
- `bash`, `awk` and `date` (GNU coreutils)
- Root access

Check that RAPL is available:

```bash
cat /sys/class/powercap/intel-rapl:*/name
```

The command must print at least `package-0`. The folder is called `intel-rapl` on AMD CPUs too.

## Why `sudo`?

In 2020, the [PLATYPUS](https://platypusattack.com/) attack showed that an unprivileged program could infer encryption keys by watching the RAPL counters (CVE-2020-8694). Since Linux 5.10, only root can read `energy_uj`. [Intel recommends](https://www.intel.com/content/www/us/en/developer/articles/technical/software-security-guidance/advisory-guidance/running-average-power-limit-energy-reporting.html) keeping this restriction.

> [!WARNING]
> Earlier versions of this README advised opening these files to everyone with `chmod a+r` or a udev rule. Do not follow that advice any more. If you did, undo it:
>
> ```bash
> sudo rm -f /etc/udev/rules.d/99-rapl.rules
> sudo chmod 400 /sys/class/powercap/intel-rapl*/*/energy_uj
> ```

## Configuration

Edit these values at the top of `co2_rapl.sh`:

| Variable | Role | Default |
|---|---|---|
| `CO2_FACTOR` | Emission factor, in kg CO2e/kWh | `0.041` (France, 2025) |
| `SAMPLE_INTERVAL` | Interval between two measurements, in seconds. Stay below 60 | `1` |

### Emission factors by country

2025 values, over the life cycle of electricity generation:

| Country | Factor (kg CO2e/kWh) |
|---|---|
| Norway | 0.028 |
| France | 0.041 |
| Germany | 0.330 |
| United States | 0.384 |
| China | 0.525 |

Source: [Ember (2026), via Our World in Data](https://ourworldindata.org/grapher/carbon-intensity-electricity), rounded to the gram. You will find the other countries there. For a regulatory assessment, use the factor your method requires, for example the one in [ADEME's Base Empreinte](https://base-empreinte.ademe.fr/).

## Troubleshooting

**“aucun compteur RAPL” (no RAPL counter)**: load the kernel module, then run the script again.

```bash
sudo modprobe intel_rapl_msr
```

To load it at every boot:

```bash
echo "intel_rapl_msr" | sudo tee /etc/modules-load.d/intel-rapl.conf
```

If the error persists, your CPU or kernel does not support RAPL, or you are in a virtual machine.

**“lecture de l'énergie réservée à root” (energy readable by root only)**: run the script with `sudo`.

## Test the script

The test uses fake counters. It needs neither RAPL nor root.

```bash
bash tests/test_co2_rapl.sh
```

## Going further

- [Scaphandre](https://hubblo-org.github.io/scaphandre-documentation/): energy consumption monitoring agent
- [Alumet](https://alumet.dev/): measurement tool that combines several sources, including RAPL and Nvidia graphics cards

### References

- G. Raffin, D. Trystram, [*Dissecting the software-based measurement of CPU energy consumption: a comparative analysis*](https://arxiv.org/abs/2401.15985), 2024
- M. Jay et al., [*An experimental comparison of software-based power meters: focus on CPU and GPU*](https://doi.org/10.1109/CCGrid57682.2023.00020), CCGrid 2023 ([full text](https://perso.ens-lyon.fr/laurent.lefevre/pdf/CCGRID2023_Ostapenco_Jay_Lefevre.pdf))
- K. N. Khan et al., [*RAPL in Action: Experiences in Using RAPL for Power Measurements*](https://doi.org/10.1145/3177754), ACM TOMPECS, 2018 ([full text](https://helda.helsinki.fi/server/api/core/bitstreams/bdc6c9a5-74d4-494b-ae83-860625a665ce/content))
- M. Lipp et al., [*PLATYPUS: Software-based Power Side-Channel Attacks on x86*](https://platypusattack.com/), IEEE S&P 2021

## Contributing

Open an issue or a pull request. The [contribution guide](CONTRIBUTING.md) (in French) describes the steps.

## Licence

[CC0 1.0](LICENSE)
