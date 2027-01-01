# Filesystem-OFS

## Offline engineering handbook

The [Amiga OFS handbook](docs/OFS.pdf) explores **Checksummed data blocks**. Its 60 pages include a worked image, annotated source, field tables, I/O traces, recovery exercises and a linked index.

The lab pins the provider source at [f1d67669cbb3](https://github.com/Infiltrator-Projects/Filesystem-OFS/tree/f1d67669cbb302589f7ba825777e1538253e7735). It exercises the stated geometry. The project’s qualification limits still apply.

Save the original PDF and extract the attached `workshop.zip`. With the Linux development tools listed in the lab, run these commands from the checkout root using a fresh study directory.

```sh
mkdir study
pdfdetach -save 1 -o study/workshop.zip docs/OFS.pdf
cd study
unzip -q workshop.zip
sh run.sh
python3 construct.py empty
python3 construct.py example
cmp example.img specimen.img
```

The Python constructors use the recorded sector placements for this example. The separate compiled exercise calculates the layout through the formatter. Both work on new regular files without network access. See `START.txt` and `ORIGIN` in the attachment for prerequisites and source revisions.

## Mandatory original operating-system compatibility

**Modern implementation; original filesystem behaviour; complete native compatibility.** This is a binding engineering requirement for this provider, not a claim that qualification is already complete.

- The authoritative target is the original on-disk format and the original operating system(s) for each supported historical version and variant. Use original specifications, manuals, reference implementations and observed original-system behaviour; a modern driver or utility is an independent oracle, not a substitute for the original system.
- Media created or modified by the Common V2 provider must be recognised and usable by the original system, and original-system media must be usable by the provider. Verify bidirectional creation, reading, writing, modification, remounting and native checking/repair wherever applicable. For non-file formats, apply the equivalent native lifecycle and semantics.
- Preserve native signatures, structures, allocation rules, metadata, names, limits, feature flags, ordering, recovery semantics and variant boundaries. Implement every applicable original feature; do not invent unsupported features or silently substitute another format. Default to the original-compatible profile; later legitimate native variants must be explicitly selected where necessary.
- Better algorithms, caching, memory management, indexing, allocation and defragmentation are encouraged only when their externally observable behaviour and resulting media remain fully compatible. No private on-disk journals, reserved-field markers, proprietary extensions or modernised format semantics. Do not consume reserved space contrary to original rules.
- The production implementation remains the canonical Common V2 shared object; no kernel VFS/FUSE, external formatter or alternate production engine may substitute for it. External implementations may be used as independent test oracles only.
- Qualification must include original-system interoperability on genuine hardware or an authentic original OS running in emulation/virtualisation, including both media origins, native limits and variants, and applicable native recovery/maintenance. Record OS/version, geometry, exact source revision, operations, evidence and limitations. Modern-tool exchange, internal tests, packaging, and publication are separate evidence; none alone establishes original-system parity. Never weaken tests or report unsupported operations as successful.
- Treat any discovered incompatibility as a defect, even after a stable release. Keep implementation completion, original-system interoperability and release status distinct; explicitly record unverified scope and do not claim full compatibility before it is demonstrated.


> **Provider format boundary.** OFS owns DOS0 (standard), DOS2 (international), DOS4 (directory cache) and DOS6 (long names) as native format modes of one provider. The corresponding FFS modes are out of scope. Native format selection does not imply that all operations in every mode are complete.

The Common V2 relocation path covers DOS0, DOS2, DOS4 and DOS6 with 512, 1024, 2048 and 4096 byte filesystem blocks. It handles equal block and sector sizes and smaller filesystem blocks on 4096-byte physical sectors with either 512-byte or 4096-byte logical transfers. It preserves directory cache records and long names by keeping file headers in place. The test suite checks both relocation policies at each dirty-bitmap, data, header and bitmap repair barrier. Publication assumes an aligned volume and atomic whole physical sector writes. The adapter preserves neighbouring OFS blocks during updates. A header spanning multiple physical sectors or a host transfer limit smaller than the physical sector prevents relocation.

## 1. Purpose and format scope

Amiga Original File System (DOS0, DOS2, DOS4 and DOS6), distinct from FFS. This repository owns the format-specific implementation of `OFS.so` for InfiltratorOS.

## 2. On-disk architecture and invariants

OFS retains its 24-byte data-block header and checksum. The native geometry includes block sizes from 512 to 32768 bytes, 32-bit block keys and 64-bit volume offsets. File headers use reversed pointer tables and extension chains; directory hashes, bitmap allocation, native links and cache records must remain consistent. DOS6 supports long names and overflow comments; UTF-8 API capacities are measured in bytes, not on-disk Latin-1 characters.

## 3. Common V2 implementation and capabilities

Common V2 declares probe, mount, stat, enumeration, read, write, create, remove, rename, check and format; the native engine also owns file growth, truncate, links, metadata and volume operations. Dedicated relocation/recovery provides Analyse/map, staged Defrag, 10% Growth reserve, stop and bound-target recovery. The freestanding read profile supports streaming and seek. Consult exact masks for each operation. The canonical entry point is `infiltrator_filesystem_api_v2`. Consumers must negotiate the actual profile and operation masks and use bounded, partition-relative host I/O. A source-level callback does not by itself establish that every format variant or host profile is qualified.

## 4. Integrity, mutation, allocation and recovery

Directory links can form cycles, so traversal must be bounded; refuse removal of the only rooted name of a cyclic directory tree. DOS4 cache and DOS6 block-count/comment changes must accompany namespace mutation. Whole-volume structural validation precedes explicit bitmap recovery. Independent Amiga media comparison does not establish physical BOOT handoff or every crash scenario. For destructive operations, require the applicable exclusive writable host, durability contract and format-specific validation. Never silently substitute a kernel or FUSE driver or treat a rejected or unavailable operation as success. Preserve original disk-format semantics; relocation and recovery are separate from ordinary file I/O.

## 5. Build, installation and release

The target installation is `/System/Libraries/Filesystems/OFS.so` and `/System/Resources/Manuals/Filesystems/OFS.pdf`. The project release policy is a portable amd64 DEB and a CPU-native source-first RUN, with GitHub's automatic source archive; do not treat this policy statement as verification of the current installer payload. The release workflow is the authoritative executable build and package specification. Historical adapters and test artifacts are not additional production filesystem authorities.

## 6. Qualification and limitations

[Recorded qualification workflow](https://github.com/Infiltrator-Projects/Filesystem-OFS/actions/runs/45526928256) · [Current workflows](https://github.com/Infiltrator-Projects/Filesystem-OFS/actions?query=branch%3Amain). A successful workflow establishes the tested scope only, not complete original-format parity, physical-media crash safety, or production BOOT/kernel integration. Use disposable images for destructive qualification.

## 7. Technical references and provenance

- [Provider implementation](native/filesystems/ofs/module/ofs_common.c)
- [Migration and source history](MIGRATION-PROVENANCE.md)
- [Earlier compact edition drawing source](docs/OFS.pdfstreams) and [PDF](docs/OFS.pdf)
- [Project philosophy](docs/PHILOSOPHY.md)
- [Common ABI](https://github.com/Infiltrator-Projects/Libraries)
- [Native completion matrix](docs/OFS_DOS0_COMPLETION_MATRIX.md)
- [Shared-object qualification](docs/SO_COMPLETION.md)

The original-format reference and historical migration notes describe different evidence from the current production provider. When descriptions disagree, the current exported descriptor, implementation, executable tests and exact-revision release evidence take precedence.

The canonical specification and installed manual include the historical release chronology, DOS0-DOS7 distinctions, RDB/Kickstart boot history, validation and repair tools, TD64/NSD and large-media boundaries, directory-cache limitations, LNFS and independent source references. Historical handler support is not a claim of current provider parity.

The [engineering reference](docs/OFS-TECHNICAL-REFERENCE.md) incorporates the detailed format specification and worked exercises. The PDF and Markdown are one integrated reference; superseded editions remain in Git history.

Hosted, firmware and external test builds use the upstream Common V2 header. The source archive and native installer resolve the same immutable Libraries revision as the Git checkout.
