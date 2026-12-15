# marshal_patches

This repository contains patches for [Marshal](https://unravel.org), a C serialization library by Eskil
Steenberg. The patches correct bugs, increase the speed, and add functions to build messages in shared memory.
We made them during tests of Marshal as a ROS 2 message format.

This repository does not contain the Marshal source files. Get them from the author:

- **Download:** <https://unravel.org/unravel.zip>
- **Release:** the newest file in the zip has the date 2026-07-18. We downloaded the zip on 2026-12-12.
- **SHA-256:** `3649d24213d9231606e19be3488192be5663654a2503b4a363dfbb3a8ab5b901`

The zip always has the same name. Thus a future download can contain a different release.

## Apply the patches

You must have `git` (version 2.29 or later), `unzip`, `curl` and `sha256sum`.

1. Get this repository and the zip file:

   ```sh
   git clone https://github.com/MShields1986/marshal_patches.git
   curl -fLO https://unravel.org/unravel.zip
   ```

2. Apply the patches. The output directory must not exist.

   ```sh
   marshal_patches/apply_patches.sh unravel.zip marshal
   ```

The script does these steps:

1. It makes sure that the SHA-256 of the zip file is correct.
2. It extracts the zip file into the output directory, and makes a local git repository there.
3. It applies each patch as one commit. The tag `upstream` identifies the source with no changes.
4. It makes sure that the result is the same as the source that we tested.

Git can show the message `quoted CRLF detected`. You can ignore it, because the Marshal files have CRLF line
endings.

### Apply the patches manually

Use this procedure if you cannot use the script:

```sh
mkdir marshal && unzip -q unravel.zip -d marshal && cd marshal
git init
git config core.autocrlf false
git add -A && git commit -m "Import unravel.zip"
git am --keep-cr ../marshal_patches/patches/*.patch
```

**CAUTION:** Do not remove `--keep-cr`. Without this option, git changes the line endings and the patches fail.

### Apply only some of the patches

The patches are in sequence, and some patches use the changes from the patches before them. If you apply only one
patch, it is possible that git finds a conflict. Use `git am --3way --keep-cr` to help you correct the conflict.

### Use a different release of Marshal

Set `ALLOW_OTHER_ZIP=1` before the command. The script then continues with a different zip file, but it does not
compare the result. If a patch fails:

1. Go to the output directory and correct the conflict.
2. Run `git add` for the files that you changed.
3. Run `git am --continue`.
4. Build the library and run the tests.

## Build and test

```sh
cd marshal
cmake -S . -B build && cmake --build build -j
cd build && ctest
```

All 17 tests must pass. The patched source is also a colcon package, thus you can put it in a ROS 2 workspace.

## Patches

| file | patch | type | change |
|---|---|---|---|
| 0001 | P1 | bug | The parser did not initialize the `completed` flag of members. All schemas failed with GCC and Clang. |
| 0002 | P2 | bug | For custom types, the code read after the end of `marshal_type_shift`. |
| 0003 | P3 | bug | The C layout offsets after a nested struct were incorrect. |
| 0004 | P4 | bug | `marshal_handle_free` contained `1 < 31` as an alternative to `1 << 31`. |
| 0005 | P5 | bug | Struct allocations were not set to zero. Old heap bytes went into the messages. |
| 0006 | P7 | bug | Transforms with more than 1024 deferred allocations caused a stack buffer overflow. |
| 0007 | P6 | performance | Number arrays are not set to zero before a conversion writes them. |
| 0008 | P8 | performance | Little-endian targets use native conversions (memcpy) if the types are the same. |
| 0009 | P9 | performance | The transform allocation list has a hash index. The cost decreases from O(N²) to O(N). |
| 0010 | P10 | feature | Large allocation contents can have a 64-byte alignment (optional). |
| 0011 | | feature | In-buffer handles (`marshal_inbuffer.h`) build a message directly in a buffer that the caller supplies. |
| 0012, 0013 | | build | CMake build, colcon package file and tests. |
| 0014 | P11 | bug | For arrays of structs (`Point p[3];`), the transform converted only the first element. |
| 0015 | P12 | bug | In-line arrays larger than 256 bytes lost data with no error. The parser now rejects these arrays. |
| 0016 | P13 | performance | In static handles, an allocation lookup starts at the last result, and not at the start of the message. |
| 0017 | P14 | performance | Static handles have a small cache of recent allocation lookups. |
| 0018 | | build | C++ programs can link to the functions in `marshal_inbuffer.h`. |
| 0019 | | documents | The comments and documents that we added use Simplified Technical English. |

Comments that contain `PATCH n` identify the changes in the source code. The `README.md` file in the patched source
gives more data.

## License

The Marshal license is in `marshal.h`, in the zip file. It gives permission to use, copy, modify and distribute the
software, with conditions equivalent to 0BSD. The same conditions apply to these patches.
