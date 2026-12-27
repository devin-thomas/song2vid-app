// Prints the licence texts of the Rust crates compiled into song2vid.exe, for windows\release\notices.ps1.
//   node scripts/crate-notices.ts
import { join } from 'node:path';
import { cratePackages, renderNotices } from '@uppercut-labs/third-party-notices';
import { root } from './lib/root.ts';

const entries = cratePackages({
  manifestPath: join(root, '..', 'tool', 'Cargo.toml'),
  target: 'x86_64-pc-windows-msvc',
});
process.stdout.write(
  renderNotices({
    title: 'The song2vid command',
    sections: [{ heading: 'Rust crates', entries }],
  }),
);
