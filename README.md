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
- Use the person/settings icon in the top bar to update your own name or email, change your password after verifying the current password, or regenerate your own recovery number. Staff IDs and roles are not editable there.
- To replace the existing Admin account, create a second Admin in **Staff**, sign out, sign in as the new Admin, then remove the old Admin in **Staff**. The signed-in account cannot delete itself, and the last Admin cannot be removed.
- The previous local Admin account was removed to let you set up a fresh one. On the next launch from this project folder, use the initial Admin setup screen. Existing non-Admin staff and hospital records are retained.
- **Create missing demo role accounts** generates synthetic Doctor, Nurse, and Security Auditor accounts with random passwords. The passwords appear once; copy them to your private demo notes. Do not use real patient data.
- Passwords and the recovery code are stored as salted PBKDF2 hashes. This desktop prototype still uses local JSON files and app-level controls, so it is not a production authentication system.

### Security Lab

The Security Lab is available to Admins and Security Auditors and contains four controlled exercises:

- **Access control:** Four-role permission matrix, allow/deny attempts, permission revocation, reset-to-default policy, and access decision evidence.
- **SOC logs:** Synthetic authentication and privilege events, detections, and sample incident tickets.
- **Vulnerability and patch:** Fictional findings with severity scores and simulated before/after remediation states. It does not scan devices.
- **Backup and recovery:** Snapshot, synthetic post-backup change, lab-only loss simulation, restore, and measured RTO/RPO values. It does not touch patient or room records.

Use **Export evidence** in the lab to write `security_demo_evidence.json` beside the app.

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
- Patient records with generated IDs, diagnoses, medications, treatment plans, and statuses.
- 45 categorized rooms with occupancy tracking, patient details, and occupancy charts.
- Diagnostic center with patient ID lookup and diagnostic result entry for clinical roles.
- Nurse vitals and nursing notes.
- CSV exports for patient and room records.

## Local files and privacy

The app creates `hospital_data.json` and `security_lab_demo.json` in its current working directory. Patient/room CSV exports and `security_demo_evidence.json` are written there too. When started with `.\run.ps1` from `C:\Users\CABRERA\Desktop\my_first_app`, these files are saved in that folder. Keep the files private and make backups as needed.

This prototype uses local JSON files, not SQLite or a network server. Role checks are app-level controls and are not suitable by themselves for storing real patient information or for a secured, audited clinical deployment.
