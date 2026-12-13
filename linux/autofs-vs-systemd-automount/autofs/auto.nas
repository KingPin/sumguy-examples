# /etc/auto.nas  (indirect map: keys become /mnt/nas/<key>)
# Explicit keys first. With `browse`, these show up in `ls /mnt/nas`.
media     -fstype=nfs4,rw,soft,timeo=150,retrans=3   nas.lan:/export/media
backups   -fstype=nfs4,rw,hard                       nas.lan:/export/backups

# Wildcard: any other name under /mnt/nas maps to the export of the same name.
# `&` is replaced with the key that was looked up. Wildcard keys are not browsable.
*         -fstype=nfs4,rw,soft                       nas.lan:/export/&
