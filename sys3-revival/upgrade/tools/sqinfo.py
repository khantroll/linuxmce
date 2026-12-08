import sys, struct, mmap
f=open(sys.argv[1],'rb'); m=mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ)
off=m.find(b'hsqs'); print('squashfs at', off)
s=m[off:off+96]
magic,inodes,mtime,bsize,frags,comp,blog,flags,ids,vmaj,vmin=struct.unpack('<IIIIIHHHHHH',s[:32])
root,bytes_used,idt,xat,inot,dirt,fragt,expt=struct.unpack('<QQQQQQQQ',s[32:96])
print(dict(inodes=inodes,block=bsize,frags=frags,comp={1:'gzip',2:'lzma',3:'lzo',4:'xz',5:'lz4',6:'zstd'}.get(comp),flags=hex(flags),ver=(vmaj,vmin),bytes_used=bytes_used,inode_table=inot,dir_table=dirt,frag_table=fragt))
print('have', len(m)-off, 'bytes of squashfs')
print('ar magic count', m.count(b'!<arch>\n'))
