#!/usr/bin/env node
// Prepare a separate Windows template BEFORE Godot embeds the PCK.
// Dependencies: Node 20+, npm install --no-save resedit@2.0.3, ImageMagick 6 or 7.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import * as R from 'resedit';
const [src, png, dst, version = '5.0.0', title = '发条农庄 · 星穗谷'] = process.argv.slice(2);
if (!src || !png || !dst || !/^\d+\.\d+\.\d+$/.test(version))
    throw Error('usage: node valley-win-icon.mjs windows_release_x86_64.exe icon.png new-template.exe [5.0.0] [title]');
const binary = fs.readFileSync(src);
assert.notEqual(binary.subarray(-4).toString("ascii"), "GDPC", "Already contains a Godot game pack");
const exe = R.NtExecutable.from(binary);
const sections = exe.getAllSections();
assert.equal(sections.find(s => s.info.name === 'pck')?.info.virtualSize, 8, 'Expected a clean Godot PE export template');
const resource = R.NtExecutableResource.from(exe);
const [original] = R.Resource.IconGroupEntry.fromEntries(resource.entries);
assert.equal(original?.id, 'GODOT_ICON', 'Expected the default Godot icon');
const sizes = [256,128,64,48,32,24,16];
const imageArgs = [png,'-strip','-define','icon:auto-resize='+sizes.join(','),'ico:-'];
let ico;
try { ico = execFileSync('magick', imageArgs); } catch (e) {
    if (e.code !== 'ENOENT') throw e;
    ico = execFileSync('convert', imageArgs);
}
const images = R.Data.IconFile.from(ico).icons.map(i => i.data);
assert.equal(images.length, sizes.length);
R.Resource.IconGroupEntry.replaceIconsForResource(resource.entries, original.id, original.lang, images);
const [info] = R.Resource.VersionInfo.fromEntries(resource.entries);
for (const locale of info.getAllLanguagesForStringValues()) {
    info.setFileVersion(version, locale.lang);
    info.setProductVersion(version, locale.lang);
    info.setStringValues(locale, {
        FileDescription: title, ProductName: title, InternalName: 'Pastoral Create',
        CompanyName: 'EasonTechno', ProductVersion: version, FileVersion: version,
        Comments: 'Powered by Godot Engine 4.4.1',
    });
}
info.outputToResourceEntries(resource.entries);
resource.outputResource(exe);
const output = Buffer.from(exe.generate());
const check = R.NtExecutable.from(output);
const entries = R.NtExecutableResource.from(check).entries;
const [updated] = R.Resource.VersionInfo.fromEntries(entries);
const text = updated.getStringValues(updated.getAllLanguagesForStringValues()[0]);
assert.equal(text.ProductName, title);
assert.equal(text.ProductVersion, version);
const actual = R.Resource.IconGroupEntry.fromEntries(entries)[0].icons.map(i => i.width || 256);
assert.deepEqual(actual,sizes);
for (const section of sections) {
    if (section.info.name === '.rsrc') continue;
    const current = check.getAllSections().find(s => s.info.name === section.info.name);
    assert(current);
    if (section.data) assert(Buffer.from(section.data).equals(Buffer.from(current.data)), 'Changed section ' + section.info.name);
}
fs.writeFileSync(dst, output, {flag:'wx', mode:0o755});
console.log(dst, text.ProductName, text.ProductVersion, actual);
