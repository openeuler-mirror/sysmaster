# This directory is a patch directory and is mainly used to modify dependencies

English | [简体中文](./README.md)

_Note: When **vendor** is executed, the source of crate-io is replaced with the local vendor directory. To restore the source, delete the corresponding configuration in the **.cargo/config** file._

## 1. Patch creation

- You are advised to use `git checkout -b new_patches` to create a new branch.
- Run `./vendor.sh` to create the **vendor** directory and the source code of the dependent software.
- Submit the modification in the corresponding source code directory under **vendor**.
- Use `git format-patch -n` to create a patch.
- Submit the patch to the **patch** directory of the development branch. You are advised to manage the sequence number and name properly. The patch name must end with "patch", for example, `0001-fix bug in clap 2.0.patch`.

## 2. Releasing the source code package

- Obtain the source code of the corresponding version (including the **patch** directory).
- (Optional) Tailor and customize the corresponding code.
- Run `./vendor.sh` to create the **tar.gz** source code release package.
