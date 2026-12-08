# Detection Limitations

- **Network:** iOS cannot enumerate every client, expose arbitrary MAC addresses, or bypass guest isolation. Silent, offline, remote-recording, and non-IP devices may not appear.
- **Infrared/light:** iPhone camera sensitivity varies and filters may suppress infrared. Image pixels do not establish wavelength. Ordinary lights and reflections create candidates; many cameras emit no infrared.
- **Lens reflection:** glass, mirrors, jewelry, polished materials, and ordinary lights reflect strongly. A reflection is not proof of a lens.
- **Magnetic:** readings respond to magnets, wiring, chargers, speakers, structures, and electronics. The magnetometer is not an RF detector and cannot identify surveillance intent.
- **Bluetooth:** foreground CoreBluetooth sees eligible BLE advertisements only. RSSI is not distance. Classic, silent, rotating, shielded, and non-advertising devices may not appear.
- **Acoustic:** ambient spectrum analysis cannot determine whether a microphone is recording and cannot detect silent equipment.
- **Object recognition:** common objects are not surveillance evidence. Model output depends on training data, device conditions, calibration, and measured validation.
- **Router:** management is possible only on authorized networks with compatible documented interfaces. Internet pause may differ from Wi-Fi disconnection.

No combination of these tools proves that a room is surveillance-free. Sentinel records what was observed, how it was observed, uncertainty, and what was not inspected.
