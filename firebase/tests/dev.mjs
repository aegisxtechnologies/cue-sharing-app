// Starts the local Firebase emulators (Auth, Firestore, Functions, Storage) for testing
// the app by hand. Data is saved to ./emulator-data when you stop it (Ctrl+C)
// and loaded again next time. Delete that folder for a fresh database.
//
//     npm run dev      (from firebase/tests, needs Java on the PATH)

import { spawn } from "node:child_process";
import { existsSync } from "node:fs";

const saved = existsSync(new URL("./emulator-data/firebase-export-metadata.json", import.meta.url));
const args = [
  "emulators:start",
  "--project", "demo-cueup",
  "--config", "../firebase.json",
  "--only", "auth,firestore,functions,storage",
  "--export-on-exit", "./emulator-data",
  ...(saved ? ["--import", "./emulator-data"] : []),
];
console.log(saved ? "Loading saved test data." : "No saved test data yet: starting empty.");

const child = spawn("firebase", args, { stdio: "inherit", shell: true });
child.on("exit", (code) => process.exit(code ?? 0));
