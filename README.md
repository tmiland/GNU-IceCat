# GNU-IceCat

[GNU IceCat](https://www.gnu.org/software/gnuzilla/) package for Debian based distros.

## FOR BUG REPORTS, VISIT: [bug-gnuzilla](https://lists.gnu.org/mailman/listinfo/bug-gnuzilla)

![screenshot](https://raw.githubusercontent.com/tmiland/GNU-IceCat/master/img/icecat.png)

### Install on Debian/Ubuntu

***Should work on other Debian based distro's, such as Linux Mint.***

### Repository

```shell
$ sudo curl -SsL -o /etc/apt/sources.list.d/tmiland.list https://deb.tmiland.com/debian/tmiland.list
```

```shell
$ curl -SsL https://deb.tmiland.com/debian/KEY.gpg | gpg --dearmor | sudo tee /usr/share/keyrings/tmiland-archive-keyring.gpg >/dev/null
```

```shell
$ sudo apt update
```

```shell
$ sudo apt install gnu-icecat
```

**Note**
The old package ```icecat``` was renamed to ```gnu-icecat```.

To reinstall:

```shell
$ sudo apt remove gnu-icecat && sudo apt install gnu-icecat
```

Repo: [deb.tmiland.com](https://github.com/tmiland/deb.tmiland.com)

### Releases

Each release is built from the [gnuzilla](https://git.savannah.gnu.org/cgit/gnuzilla.git)
source tree (commit
[65f2436](https://cgit.git.savannah.gnu.org/cgit/gnuzilla.git/commit/?id=65f2436c426d829bf72c5f2fe51a13c7cff5c219))
applied to the Mozilla Firefox 153.8.0esr source archive, compiled on Debian 12
(glibc 2.36 floor — Debian 12/13 and current Ubuntu/Mint).

The `.deb` is attached to each release together with its `.sha256`; install it
directly with:

```shell
$ sudo apt install ./gnu-icecat-153.8.0-1gnu1-linux-amd64.deb
```

### Build from source

GNU no longer ships IceCat binaries; the browser is built here from the
[gnuzilla](https://git.savannah.gnu.org/cgit/gnuzilla.git) source tree. The build
needs Docker and ~30 GB of free disk.

```shell
$ git clone https://github.com/tmiland/GNU-IceCat.git
$ cd GNU-IceCat
$ build/build.sh all
```

`build/build.sh` runs `makeicecat`, compiles inside a Debian 12 container, and
writes `gnu-icecat_<version>_amd64.deb` under `/mnt/fast-data/icecat-build/dist`
(override with `BUILD_ROOT`).

### Uninstall

```shell
$ sudo apt remove gnu-icecat
```
