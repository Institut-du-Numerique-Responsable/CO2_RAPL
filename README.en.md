<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Institut-du-Numerique-Responsable/.github/main/profile/assets/inr-logo-horizontal-blanc.svg">
    <img src="https://raw.githubusercontent.com/Institut-du-Numerique-Responsable/.github/main/profile/assets/inr-logo-horizontal-couleur.svg" alt="Institut du Numérique Responsable" width="300">
  </picture>
</p>

🇫🇷 [Lire en français](README.md)

# CO2_RAPL
Script using RAPL to estimate the carbon footprint of a Linux server
# 🌍 CPU Consumption and CO2 Emissions Monitor

Real-time bash script to monitor CPU energy consumption and estimate the associated CO2 emissions.

## 📋 Prerequisites

- **Operating system**: Linux
- **Processor**: Intel (or any processor supported by RAPL)
- **Permissions**: root or sudo access
- **Dependencies**: `awk`, `bash`

## 🔧 Installing RAPL

### Check that RAPL is available

```bash
ls /sys/class/powercap/intel-rapl:0/
```

If the folder exists, RAPL is already available on your system.

### Load the RAPL module (if necessary)

```bash
sudo modprobe intel_rapl_msr
```

To load it automatically at startup:

```bash
echo "intel_rapl_msr" | sudo tee /etc/modules-load.d/intel-rapl.conf
```

### Configure permissions

To avoid using `sudo` at each run:

```bash
sudo chmod -R a+r /sys/class/powercap/intel-rapl:0/
```

Or create a permanent udev rule:

```bash
echo 'SUBSYSTEM=="powercap", KERNEL=="intel-rapl:*", MODE="0444"' | sudo tee /etc/udev/rules.d/99-rapl.rules
sudo udevadm control --reload-rules
sudo udevadm trigger
```

## 🚀 Installing the script

```bash
git clone https://github.com/Institut-du-Numerique-Responsable/CO2_RAPL.git
cd CO2_RAPL
chmod +x co2_rapl.sh
```

## 💻 Usage

```bash
./co2_rapl.sh
```

The script displays in real time:
- ⚡ CPU consumption in watts
- 🌍 Estimated CO2 emissions in µg/s

### Sample output

```
⚡ Consommation CPU : 15.2340 W | 🌍 CO2 estimé : 253.9000 µg/s
⚡ Consommation CPU : 18.5670 W | 🌍 CO2 estimé : 309.4500 µg/s
```

## ⚙️ Configuration

You can change the parameters in the script:

- `CO2_FACTOR`: CO2 emission factor (default: 0.06 kg CO2/kWh for France)
- `SAMPLE_INTERVAL`: Sampling interval in seconds (default: 1)

## 🌐 CO2 factors by country

| Country | Factor (kg CO2/kWh) |
|------|----------------------|
| France | 0.06 |
| Germany | 0.40 |
| USA | 0.45 |
| China | 0.55 |
| Norway | 0.02 |

## 🐛 Troubleshooting

### Error: "Permission denied"

```bash
sudo chmod -R a+r /sys/class/powercap/intel-rapl:0/
```

### Error: "No such file or directory"

Your processor does not support RAPL or the module is not loaded:

```bash
sudo modprobe intel_rapl_msr
```

### Check compatible processors

RAPL is available on Intel processors since Sandy Bridge (2011) and on some AMD Ryzen processors.

```bash
lscpu | grep "Model name"
```

## 📊 Limitations

- The measurements cover only the CPU package (not the GPU, RAM, etc.)
- The CO2 factor is an estimate based on the national energy mix
- Accuracy depends on hardware support for RAPL

## 📝 Licence

[CC0 1.0](LICENSE)

## 🤝 Contributing

Contributions are welcome! Feel free to open an issue or a pull request.
