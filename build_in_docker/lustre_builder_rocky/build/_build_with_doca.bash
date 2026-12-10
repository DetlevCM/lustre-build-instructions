#/usr/bin/bash

cd /build

if [ $(grep -q 'VERSION="9' /etc/os-release) ] ;
then
dnf install -y /build/doca/doca-host-3.6.0-070000_26.10_rhel9.x86_64.rpm
elif [ $(grep -q 'VERSION="10' /etc/os-release) ] ;
dnf install -y /build/doca/doca-host-3.6.0-070000_26.10_rhel10.x86_64.rpm
fi

dnf install -y doca-all

dnf download openmpi-devel
rpm -iv --nodeps ./openmpi-devel-*.x86_64.rpm

dnf install -y Lmod
## "disable" (by renaming the binary) Lmod
mv /usr/share/lmod/lmod/libexec/lmod /usr/share/lmod/lmod/libexec/lmod_off


