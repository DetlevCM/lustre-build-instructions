#/usr/bin/bash

cd /build

if [ $(grep -wic 'VERSION="9' /etc/os-release) ] ;
then
dnf install -y /build/doca/doca-host-3.6.0-070000_26.10_rhel9.x86_64.rpm
elif [ $(grep -wic 'VERSION="10' /etc/os-release) ] ;
then
dnf install -y /build/doca/doca-host-3.6.0-070000_26.10_rhel10.x86_64.rpm
fi

#dnf install -y doca-all
dnf install -y  mlnx-ofa_kernel-source mlnx-ofa_kernel-devel

## not a good setup, limits to one install at a time
## risks of name collision otherwise
mkdir -p /build/tmp_openmpi_devel
cd /build/tmp_openmpi_devel
dnf download openmpi-devel
rpm -iv --nodeps ./openmpi-devel-*.x86_64.rpm
mv ./openmpi-devel-*.x86_64.rpm ../
cd /build
rm -rf /build/tmp_openmpi_devel

dnf install -y Lmod
## "disable" (by renaming the binary) Lmod
mv /usr/share/lmod/lmod/libexec/lmod /usr/share/lmod/lmod/libexec/lmod_off


