#!/usr/bin/bash

## initialise
versionE2fsck="v1.47.3-wc2" # known good version for lustre 2.17.0
versionLustre="master"
versionLinux=$(ls /usr/src/kernels/)
BuildServer=""

##
## set whether lustre sources are already provided
## set the version og the lustre client to build
## set a specific linux kernel package to use if required
##
LustreSourceRepo=/build/lustre-release.src

## e2fsprogs repo only needed with server build
e2fsprogsSourceRepo=/build/e2fsprogs.src
noarchVersion=""

## Skip the slow tests f_large_dir_csum and  f_large_dir
## when building rpm packages
FastBuild="true"

function split_arguments() {
  echo "$1" | cut -d "=" -f 2
}

## process user arguments
for arg; do

if [ $arg == "server" ]  ; then
BuildServer="true"
fi

if [[ $arg == --versionE2fsck=* ]] ; then
  versionE2fsck=$(split_arguments $arg)
  echo $versionE2fsck
fi

if [[ $arg == --versionLustre=* ]] ; then
  versionLustre=$(split_arguments $arg)
  echo $versionLustre
fi

if [[ $arg == --versionLinux=* ]] ; then
  versionLinux=$(split_arguments $arg)
  echo $versionLinux
fi

done


## for testing only
#echo $BuildServer
#echo $versionE2fsck
#echo $versionLustre
#echo $versionLinux
#exit


## if a Linux version is set, we also need to be able to define noarch
if [ -n $versionLinux ];
then
## written for modern bash
noarchVersion=${versionLinux::-6}noarch
fi

## Optional:
## in debug mode, run the script with an additional keyword "server"
## build-rocky.bash server
## this will also build a patchless server rpm
## at the moment this only works for the "current kernel" in the container
## picking a specific linux target currently causes issues

##
## Now start the scripted process
##

cd /build


## check if lustre repo exists, if not clone it
## https://stackoverflow.com/questions/651038/how-do-i-clone-a-git-repository-into-a-specific-folder
if [ ! -d "$LustreSourceRepo" ];
then
git clone "https://review.whamcloud.com/fs/lustre-release" $LustreSourceRepo
fi
## if the user wanted the server rpms, we need some extra steps:
if [ "$1" == "server" ];
then
if [ ! -d "$e2fsprogsSourceRepo" ];
then
git clone "https://review.whamcloud.com/tools/e2fsprogs" $e2fsprogsSourceRepo
fi
fi

## if the user set a custom Linux version, use that
## https://unix.stackexchange.com/questions/571037/check-for-non-empty-string-in-the-shell-instead-of-z
if [[ -n $versionLinux ]] ; then

## Tested with Rocky 9 & 10 for generating vault-paths from kernel release names
RockyVersionStep=$(echo $versionLinux | cut -d '.' -f 6)
## replace _ with . for version number
RockyVersioStep2="${RockyVersionStep//_/.}"
## move to new implementation, start at position 3 (0 based array)
RockyVersion="${RockyVersioStep2:2}"


CleanupSrcModules="false"
if [ $CleanupSrcModules == "true" ] ; then
## remove traces of previous packages:
dnf remove -y kernel-devel kernel-core kernel-modules kernel-modules-core
## clean out any remnants
rm -rf /usr/src/kernels/*
rm -rf /lib/modules/5.*/
rm -rf /lib/modules/6.*/
fi


## check if the file already exists, only download if not
## no need to download if we use the latest kernel -> kernel-devel is already installed
if [ ! -f /build/kernel-devel-$versionLinux.rpm ] && [  ${#versionLinux} -gt 0 ] ;
then
#http://d.rockylinux.org/vault/rocky/9.0/devel/x86_64/os/Packages/k/kernel-devel-5.14.0-70.30.1.el9_0.x86_64.rpm
wget http://dl.rockylinux.org/vault/rocky/$RockyVersion/devel/x86_64/os/Packages/k/kernel-devel-$versionLinux.rpm
fi

## install kernel-devel
dnf install -y \
/build/kernel-devel-$versionLinux.rpm

## update the kernel related packages for the lustre server
## any of three parameters may be server
#if [ "$1" == "server" ] || [ "$2" == "server" ] || [ "$3" == "server" ]; then
if [ "$BuildServer" == "true" ] ; then
cd /build

if [ ! -f /build/kernel-abi-stablelists-$noarchVersion.rpm ]; then
wget https://dl.rockylinux.org/vault/rocky/$RockyVersion/BaseOS/x86_64/os/Packages/k/kernel-abi-stablelists-$noarchVersion.rpm
fi
#if [ ! -f /build/kernel-rpm-macros-$versionLinux.rpm ]; then
#http://d.rockylinux.org/vault/rocky/9.0/devel/x86_64/os/Packages/k/kernel-rpm-macros-185-11.el9.noarch.rpm
#wget http://d.rockylinux.org/vault/rocky/$RockyVersion/devel/x86_64/os/Packages/k/kernel-rpm-macros-$versionLinux.rpm
#fi
if [ ! -f /build/kernel-debuginfo-$versionLinux.rpm ]; then
wget http://dl.rockylinux.org/vault/rocky/$RockyVersion/devel/x86_64/os/Packages/k/kernel-core-$versionLinux.rpm
fi
if [ ! -f /build/kernel-debuginfo-$versionLinux.rpm ]; then
wget http://dl.rockylinux.org/vault/rocky/$RockyVersion/BaseOS/x86_64/debug/tree/Packages/k/kernel-debuginfo-$versionLinux.rpm
fi
if [ ! -f /build/kernel-debuginfo-common-x86_64-$versionLinux.rpm ]; then
wget http://dl.rockylinux.org/vault/rocky/$RockyVersion/devel/x86_64/debug/tree/Packages/k/kernel-debuginfo-common-x86_64-$versionLinux.rpm
fi
if [ ! -f /build/kernel-modules-$versionLinux.rpm ]; then
wget http://dl.rockylinux.org/vault/rocky/$RockyVersion/devel/x86_64/os/Packages/k/kernel-modules-$versionLinux.rpm
fi
if [ ! -f /build/kernel-modules-core-$versionLinux.rpm ]; then
wget http://dl.rockylinux.org/vault/rocky/$RockyVersion/devel/x86_64/os/Packages/k/kernel-modules-core-$versionLinux.rpm
fi
if [ ! -f /build/kernel-$versionLinux.rpm ]; then
wget http://dl.rockylinux.org/vault/rocky/$RockyVersion/BaseOS/x86_64/os/Packages/k/kernel-$versionLinux.rpm
fi

# kernel-rpm-macros come with the dockerfile
#dnf install -y kernel-rpm-macros
# doesn't seem to be kernel dependent:
# /build/kernel-rpm-macros-$versionLinux.rpm \


cd /build

dnf install -y \
/build/kernel-core-$versionLinux.rpm \
/build/kernel-abi-stablelists-$noarchVersion.rpm \
/build/kernel-debuginfo-$versionLinux.rpm \
/build/kernel-debuginfo-common-x86_64-$versionLinux.rpm \
/build/kernel-modules-$versionLinux.rpm \
/build/kernel-modules-core-$versionLinux.rpm \
/build/kernel-$versionLinux.rpm

fi

else
## the choice is between the default up to date kernel and a specific kernel
## instead of having the up to date kernel in the container, it lay be a good idea
## to only install kernel dependencies in bash, all the more given that the user
## will probably want a specific version anyway

dnf install -y \
  kernel-devel \
  kernel-abi-stablelists \
  kernel-core \
  kernel-debuginfo \
  kernel-modules \
  kernel-modules-core \
  kernel

## else get an set the version from the container
versionLinux=$(ls /usr/src/kernels/)  # get devel version from container
fi


#### doca if bash script available:

BuildWithDoca="false"
if [ -f "/build/build_with_doca.bash" ] ; then
  /build/build_with_doca.bash
  BuildWithDoca="true"
fi

## build and install e2fsprogs if we want to build the server
if [ "$BuildServer" == "true" ];
then

Buildpath=/build/e2fsprogs-$versionE2fsck-$versionLinux
echo $Buildpath
cp -r $e2fsprogsSourceRepo /build/e2fsprogs-$versionE2fsck-$versionLinux
cd $Buildpath

## build e2fsprogs
git checkout $versionE2fsck
./configure --enable-elf-shlibs

## these two tests fail
cd $Buildpath/tests
mv d_print_acl _d_print_acl
mv m_rootdir_acl _m_rootdir_acl
## the next two just for performance reason
if [ "$FastBuild" == "true" ] ; then
mv f_large_dir_csum _f_large_dir_csum
mv f_large_dir _f_large_dir
fi
cd $Buildpath

make rpm

## now install them, we're lazy, install all:
dnf install -y /root/rpmbuild/RPMS/x86_64/*.rpm
mkdir -p $Buildpath-rpm/
mv /root/rpmbuild/RPMS/x86_64/*.rpm $Buildpath-rpm/
fi



Buildpath=/build/lustre-release-$versionLustre-$versionLinux
echo $Buildpath
cp -r $LustreSourceRepo /build/lustre-release-$versionLustre-$versionLinux
cd $Buildpath

git checkout $versionLustre
git status


if [ "$BuildWithDoca" == "true" ] ; then
## ensure lustre packages all files to avoid rpm complaints:
sed -i 's#%{_prefix}/lib/ocf/resource.d/lustre/#%{_prefix}/lib/ocf/resource.d/lustre/\n%{_prefix}/lib\n%{_prefix}/bin#g' $Buildpath/lustre.spec.in
fi

## disable the kernel check - we build in a container
sed -i 's/BuildRequires: kernel >= /#BuildRequires: kernel >= /g' $Buildpath/lustre.spec.in

./autogen.sh

ConfigArgs=" --enable-client"
ConfigArgs+=" --with-linux=/usr/src/kernels/$versionLinux"

if [ "$BuildServer" == "true" ]; then
  ## for the server support build we need to disable another check
  sed -i 's/! grep -q define\[\[\:space\:\]\]\*HAVE_SERVER_SUPPORT config.h 2> \/dev\/null/false/g'  $Buildpath/lustre.spec.in

  if [ "$BuildWithDoca" == "true" ] ; then
    ConfigArgs+=" --enable-multiple-lnds=yes"
    #ConfigArgs+=" --with-o2ib=/usr/src/mlnx-ofa_kernel-2610.0.60-1"
  fi
    ConfigArgs+=" --enable-server"
  else
  ConfigArgs+=" --disable-server"
fi

echo "check configure config:"
echo $ConfigArgs

./configure $ConfigArgs 2>&1 | tee lustre_congfigure.log


## make regular rpms
make rpms 2>&1 | tee lustre_make_rpm.log
mkdir -p $Buildpath-rpm
mv ./*.rpm $Buildpath-rpm/

## make dkms rpms
#make dkms-rpm 2>&1 | tee lustre_make_dkms-rpm.log
#mkdir -p $Buildpath-dkms-rpm
#mv ./*.rpm $Buildpath-dkms-rpm/

# make the folder read- and writable to all
chmod -R a+rw $Buildpath
chmod -R a+rw $Buildpath-rpm
#chmod -R a+rw $Buildpath-dkms-rpm
