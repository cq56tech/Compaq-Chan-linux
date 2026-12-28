name: LFS temporary tools

on:
  workflow_dispatch:
  push:
    paths:
      - ".github/workflows/temptools.yml"

permissions:
  contents: read
  actions: read

jobs:
  temptools:
    runs-on: ubuntu-24.04
    timeout-minutes: 350
    env:
      LFS: /mnt/lfs
    steps:
      - uses: actions/checkout@v7

      - name: Host tools
        run: |
          sudo apt-get update
          sudo apt-get install -y build-essential bison gawk texinfo m4 wget
          sudo ln -sf bash /bin/sh

      - name: Restore toolchain from the last successful run
        env:
          GH_TOKEN: ${{ github.token }}
        run: |
          id=$(gh run list --repo "$GITHUB_REPOSITORY" --workflow "LFS toolchain" \
                 --status success --limit 1 --json databaseId --jq '.[0].databaseId')
          gh run download "$id" --repo "$GITHUB_REPOSITORY" -n compaq-chan-toolchain
          sudo mkdir -p $LFS/sources
          sudo chown -R "$USER" $LFS
          tar -C $LFS -xpf toolchain.tar.xz
          rm toolchain.tar.xz

      - name: Download and verify sources
        run: |
          cd $LFS/sources
          wget -nv https://ftp.osuosl.org/pub/lfs/lfs-packages/lfs-packages-13.1.tar
          tar -xf lfs-packages-13.1.tar --strip-components=1
          rm lfs-packages-13.1.tar
          wget -nv -O md5sums https://www.linuxfromscratch.org/lfs/downloads/13.1-systemd/md5sums
          md5sum -c md5sums

      - name: Build temporary tools
        run: env -i HOME="$HOME" LFS="$LFS" bash scripts/temptools.sh

      - name: Pack result
        run: tar -C $LFS -cJf temptools.tar.xz bin lib sbin lib64 usr tools etc var

      - uses: actions/upload-artifact@v7
        with:
          name: compaq-chan-temptools
          path: temptools.tar.xz
          retention-days: 7
