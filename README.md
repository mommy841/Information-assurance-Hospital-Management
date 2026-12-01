# Careline Hospital

Careline Hospital is a local-first desktop prototype built with Flutter. It runs on Windows and saves its records on the same PC.

## Run on Windows

### Requirements

- Windows 10 or 11.
- Flutter SDK installed and available in PowerShell as `flutter`.
- Visual Studio Community or Build Tools with the **Desktop development with C++** workload. Visual Studio Code by itself is not enough to build a Windows desktop app.

### First-time setup

1. Open PowerShell in this project folder (the folder containing `pubspec.yaml`).
2. Check Flutter and its Windows build tools:

   ```powershell
   flutter doctor -v
   ```

3. If Windows desktop support is disabled, enable it:

   ```powershell
   flutter config --enable-windows-desktop
   ```

4. Download the project packages:

   ```powershell
   flutter pub get
   ```
flutter 
### Start the app

From the project folder, run either command:

```powershell
flutter run -d windows
```

or:

```powershell
.\run.ps1
```

If PowerShell blocks the script, use the direct `flutter run -d windows` command above. If there is no Admin in the local records, the app opens the initial Admin setup—even if older Doctor/Nurse records already exist. Once an Admin exists, the app opens sign-in instead. Staff sign in with their generated 8-digit Staff ID or email address.

### Admin account recovery and staff setup

- Account creation displays a one-time personal 8-digit recovery number. Staff should remember it and share it privately with an Admin only when requesting a password reset. Admins reset other staff passwords from **Staff** after verifying that number. Admins can issue a new personal recovery number after checking the staff member's identity.
- Initial Admin setup also displays an emergency Admin recovery code. Save it somewhere private, separate from the PC; use **Forgot Admin password?** only if no other Admin can perform the reset.
- Admins can add another Admin from **Staff**. The app prevents deleting the currently signed-in account and prevents deleting or demoting the last Admin. Keep at least two Admin accounts and the recovery code available for classroom demonstrations.
- The initial Admin setup screen appears only when no Admin is saved. If you restore an older backup, the available Admin accounts come from that saved version.
- Use the person/settings icon in the top bar to update your own name or email, change your password after verifying the current password, or regenerate your own recovery number. Staff IDs and roles are not editable there.
- To replace the existing Admin account, create a second Admin in **Staff**, sign out, sign in as the new Admin, then remove the old Admin in **Staff**. The signed-in account cannot delete itself, and the last Admin cannot be removed.
- **Create missing demo role accounts** generates synthetic Doctor, Nurse, and Security Auditor accounts with random passwords. The passwords appear once; copy them to your private demo notes. Do not use real patient data.
- Passwords and the recovery code are stored as salted PBKDF2 hashes. This desktop prototype still uses local JSON files and app-level controls, so it is not a production authentication system.

### Security Lab

The Security Lab is available to Admins and Security Auditors and contains four controlled exercises:

- **Access control:** Four-role permission matrix, allow/deny attempts, permission revocation, reset-to-default policy, and access decision evidence.
- **SOC logs:** Synthetic authentication and privilege events, detections, and sample incident tickets.
- **Vulnerability and patch:** Fictional findings with severity scores and simulated before/after remediation states. It does not scan devices.
- **Backup and recovery:** Snapshot, synthetic post-backup change, lab-only loss simulation, restore, and measured RTO/RPO values. It does not touch patient or room records.

Use **Export evidence** in the lab to write `security_demo_evidence.json` beside the app.

### Hospital data history and recovery

- Admins can open **Backups & history** from the navigation.
- The app keeps up to 50 rolling snapshots before and after saved changes. Snapshots include the hospital and security-lab JSON files. The app writes through a temporary file and preserves a previous copy during replacement; on startup it tries the previous file and then valid snapshots if a data file is missing or damaged.
- Record history captures create, update, and delete events for staff, patients, rooms, and diagnostics, including actor, time, and before/after values. Password and recovery hashes are excluded. The history is limited to the latest 1,000 events.
- Configure an external folder in **Backups & history** (for example, an external drive or approved synced folder). Backups are mirrored there on saves. A backup on the same physical disk does not protect against loss of that PC.
- Select **Create backup now** before a demonstration or restore test. Restore replaces both JSON files with the chosen snapshot after first preserving the current files. Restoring an old snapshot can remove accounts and records created after that snapshot.
- If the PC is replaced, copy the external `careline_backups` folder into the app's working directory before starting the app. The app can then recover the latest valid hospital and lab files. Reconfigure the external location afterward.
- Local snapshots and the change history are not encrypted. This prototype is for synthetic data only; do not use real patient information.

### Patient billing demo

- Admins can open **Billing** to see room-stay charges, payment history, and each patient's current balance.
- Occupying a patient or emergency room starts a billable stay when a patient ID is entered. Vacating that room closes the stay. The patient ID must be consistent between stays for the balances to combine.
- The demo starts with editable sample daily rates of PHP 2,500 for a patient room and PHP 4,000 for an emergency room. New rates affect new stays only; each existing stay keeps its original rate.
- Charges use calendar days with a one-day minimum. The balance is room charges minus recorded payments; it can become negative if payments exceed charges.
- Admins can add a payment with amount, method, receipt/reference, and recording staff, then export the current ledger as `billing.csv` beside the app. Billing entries are also saved in `hospital_data.json` and included in backup/history snapshots.
- This is a demonstration ledger, not a production billing/accounting system: it does not calculate procedures, medicines, insurance, taxes, discounts, or official invoices, and currency/rates require local validation before any real use.

### Fix “Unable to find suitable Visual Studio toolchain”

Flutter needs Microsoft's Windows C++ compiler to build the desktop app. **Visual Studio Code alone does not include it.** Install Visual Studio Community or Visual Studio Build Tools, and in Visual Studio Installer select the **Desktop development with C++** workload. Then close and reopen PowerShell and check:

```powershell
flutter doctor -v
flutter devices
```

Resolve any remaining items under **Visual Studio - develop Windows apps**, then run `flutter run -d windows` again. See Flutter's [Windows setup guide](https://docs.flutter.dev/platform-integration/windows/setup) and Microsoft's [C++ tools installation guide](https://learn.microsoft.com/en-us/cpp/build/vscpp-step-0-installation).

### Build a Windows release

```powershell
flutter build windows
```

The release output is created under `build\windows\x64\runner\Release` (the exact intermediate folder can vary with the Flutter version).

## Features

- Role-specific Admin, Doctor, Nurse, and Security Auditor access.
- Patient records with generated, sequential `PT-####` IDs, diagnoses, medications, treatment plans, and statuses. The generated ID is shown after saving.
- 45 categorized rooms with occupancy tracking. Staff can select a registered patient (which fills the generated ID), type patient details and an ID manually, or assign the room to a staff worker.
- Diagnostic center with patient ID lookup and diagnostic result entry for clinical roles.
- Nurse vitals and nursing notes.
- CSV exports for patient and room records.
- Admin billing ledger for patient/emergency room stays, payments, balances, and a billing CSV export.

## Local files and privacy

The app creates `hospital_data.json`, `security_lab_demo.json`, and `careline_backup_config.json` in its current working directory. It stores rolling snapshots in `careline_backups`. Patient/room CSV exports, `billing.csv`, and `security_demo_evidence.json` are written there too. When started with `.\run.ps1` from `C:\Users\CABRERA\Desktop\my_first_app`, these files are saved in that folder. Keep the files private.

This prototype uses local JSON files, not SQLite or a network server. Role checks are app-level controls and are not suitable by themselves for storing real patient information or for a secured, audited clinical deployment.
