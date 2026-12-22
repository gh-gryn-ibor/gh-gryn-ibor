import { readFile } from "node:fs/promises";
import { spawn } from "node:child_process";
import path from "node:path";

const secretsPath = path.join(
  process.env.USERPROFILE,
  "_grynibor-secrets",
  ".virtual-coworker-secrets.json",
);
const secrets = JSON.parse(await readFile(secretsPath, "utf8"));
const key = secrets.accounts.github_organizations.gryniborg.github.gpg_signing_key;
const passphrase = key.passphrase;
if (typeof passphrase !== "string" || passphrase.length === 0) {
  throw new Error("The protected GPG passphrase is missing.");
}

const match = /^([A-Za-z]):[\\/](.*)$/.exec(key.keyring_path);
if (!match) {
  throw new Error("The protected GPG keyring path is invalid.");
}
const gpgHome = `/${match[1].toLowerCase()}/${match[2].replace(/[\\/]/g, "/")}`;
const gpg = "C:\\Program Files\\Git\\usr\\bin\\gpg.exe";
const args = [
  "--homedir",
  gpgHome,
  "--batch",
  "--pinentry-mode",
  "loopback",
  "--passphrase-fd",
  "0",
  ...process.argv.slice(2),
];
const child = spawn(gpg, args, {
  stdio: ["pipe", "inherit", "inherit"],
  windowsHide: true,
});

child.stdin.end(`${passphrase}\n`);
child.on("error", (error) => {
  console.error(error.message);
  process.exitCode = 1;
});
child.on("exit", (code, signal) => {
  process.exitCode = signal ? 1 : (code ?? 1);
});
