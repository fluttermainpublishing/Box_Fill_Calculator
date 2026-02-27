import 'package:flutter/material.dart';

void main() => runApp(const BoxFillApp());

class BoxFillApp extends StatelessWidget {
  const BoxFillApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const CalculatorScreen(),
    );
  }
}

class Conductor {
  String awg;
  int quantity;
  Conductor(this.awg, this.quantity);
}

class Device {
  String awg;
  int gangs;
  Device(this.awg, this.gangs);
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // NEC Table 314.16(B) - Volume Allowance in Cubic Inches
  final Map<String, double> awgVol = {
    "18": 1.50,
    "16": 1.75,
    '14': 2.00,
    '12': 2.25,
    '10': 2.50,
    '8': 3.00,
    '6': 5.00,
  };

  List<Conductor> conductors = [];
  List<Device> devices = [];
  
  int groundCount = 0;
  String groundAwg = 'select';

  bool hasClamps = false;
  bool hasSupport = false;

  String selectedAwg = '14';
  int selectedGangs = 1; // Default to 1-gang for device entry
  final TextEditingController qtyController = TextEditingController(text: '1');
  final TextEditingController groundQtyController = TextEditingController(text: '0');

  double calculateTotal() {
    double total = 0.0;
    List<int> allAwgsInBox = [];

    // 1. Conductor Fill
    for (var c in conductors) {
      total += (awgVol[c.awg]! * c.quantity);
      allAwgsInBox.add(int.parse(c.awg));
    }

    // Determine largest circuit wire for Hardware/Fittings/EGC (NEC 314.16B)
    String? maxAwg;
    if (allAwgsInBox.isNotEmpty) {
      maxAwg = allAwgsInBox.reduce((a, b) => a < b ? a : b).toString();
    }

    // 2. Device Fill (The Fixed Logic: 2 allowances per strap/gang)
    for (var d in devices) {
      total += (awgVol[d.awg]! * 2 * d.gangs);
    }

    // 3. EGC (Section 3) - Based on largest Conductor in Box
   if (groundCount > 0 && maxAwg != null) {
      total += awgVol[maxAwg]!;
      if (groundCount > 4) {
        total += (groundCount - 4) * (awgVol[maxAwg]! * 0.25);
      }
    }

    // 4. Hardware/Fittings (Section 4) - Based on largest conductor entering box
    if (maxAwg != null) {
      if (hasClamps) total += awgVol[maxAwg]!;
      if (hasSupport) total += awgVol[maxAwg]!;
    }

    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Conductor Box Fill Calculator"),
        backgroundColor: Colors.blue.shade100,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Reset All",
            onPressed: () {
              setState(() {
                conductors.clear();
                devices.clear();
                groundCount = 0;
                groundAwg = 'select';
                hasClamps = false;
                hasSupport = false;
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // RESULTS Card
            Card(
              color: const Color.fromARGB(255, 230, 230, 230),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const Text("Volume Required:", style: TextStyle(fontSize: 16)),
                    Text("${calculateTotal().toStringAsFixed(2)} in³",
                         style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color.fromARGB(255, 109, 164, 247))),
                  ],
                ),
             ),
            ),
            const SizedBox(height: 25),

            // SECTION 1: CONDUCTORS
            const Text("1. Conductors", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Row(
              children: [
                DropdownButton<String>(
                  value: selectedAwg,
                  items: awgVol.keys.map((s) => DropdownMenuItem(value: s, child: Text("#$s AWG"))).toList(),
                  onChanged: (val) => setState(() => selectedAwg = val!),
                ), 
                const SizedBox(width: 15),
                SizedBox(width: 50, child: TextField(controller: qtyController, keyboardType: TextInputType.number)),
                const SizedBox(width: 15),
                ElevatedButton.icon(
                  onPressed: () => setState(() => conductors.add(Conductor(selectedAwg, int.parse(qtyController.text)))),
                  icon: const Icon(Icons.add), label: const Text("Add Wires"),
                ),
              ],
            ),
            ...conductors.map((c) => ListTile(
              dense: true,
              title: Text("${c.quantity}x #${c.awg} AWG"),
              trailing: IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => setState(() => conductors.remove(c))),
            )),
          const Text("Note: NEC does NOT count \"Pigtails\" as conductors.", style: TextStyle(fontSize: 11, color: Colors.grey)),


            const Divider(height: 40),
           
            // SECTION 2: DEVICES
            const Text("2. Devices", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const Text("Select width and wire size attached to the device:"),
            const SizedBox(height: 10),
            Row(
              children: [
                // Toggle for 1-gang vs 2-gang
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text("1-Gang")),
                    ButtonSegment(value: 2, label: Text("2-Gang")),
                  ],
                  selected: {selectedGangs},
                  onSelectionChanged: (val) => setState(() => selectedGangs = val.first),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                DropdownButton<String>(
                  value: selectedAwg,
                  items: awgVol.keys.map((s) => DropdownMenuItem(value: s, child: Text("on #$s AWG"))).toList(),
                  onChanged: (val) => setState(() => selectedAwg = val!),
                ),
                const SizedBox(width: 20),
                ElevatedButton.icon(
                  onPressed: () => setState(() => devices.add(Device(selectedAwg, selectedGangs))),
                  icon: const Icon(Icons.add_box), label: const Text("Add Device"),
                ),
              ],
            ),
            ...devices.map((d) => ListTile(
              dense: true,
              leading: Icon(d.gangs == 1 ? Icons.looks_one : Icons.looks_two),
              title: Text("${d.gangs}-Gang device on #${d.awg} wire"),
              subtitle: Text("Allowance: ${(awgVol[d.awg]! * 2 * d.gangs).toString()} in³"),
              trailing: IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => setState(() => devices.remove(d))),
            )),


            const Divider(height: 40),

            // SECTION 3: GROUNDING
            _sectionHeader("3. Equipment Grounding Conductors", Icons.g_mobiledata),
            Row(
              children: [
                DropdownButton<String>(
                  value: groundAwg == 'select' ? null : groundAwg,
                  items: awgVol.keys.map((s) => DropdownMenuItem(value: s, child: Text("Largest Ground: #$s"))).toList(),
                  onChanged: (val) => setState(() => groundAwg = val!),
                ),
                const SizedBox(width: 20),
                SizedBox(
                  width: 100, 
                  child: TextField(
                    decoration: const InputDecoration(labelText: "Total Count"),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setState(() => groundCount = int.tryParse(v) ?? 0),
                  )
                ),
              ],
            ),
            const Text("Note: NEC counts all grounds as 1 allowance (up to 4 wires).", style: TextStyle(fontSize: 11, color: Colors.grey)),

            const Divider(height: 40),

            // SECTION 4: HARDWARE & FITTINGS
            _sectionHeader("4. Hardware & Fittings", Icons.construction),
            SwitchListTile(
              title: const Text("Internal Clamps"),
              subtitle: const Text("Add 1 allowance (based on largest circuit wire)"),
              value: hasClamps, 
              onChanged: (v) => setState(() => hasClamps = v)
            ),
            SwitchListTile(
              title: const Text("Hickey / Support Stud"),
              subtitle: const Text("Add 1 allowance (based on largest circuit wire)"),
              value: hasSupport, 
              onChanged: (v) => setState(() => hasSupport = v)
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue.shade700),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
} 