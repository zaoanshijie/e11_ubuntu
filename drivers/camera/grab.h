#include <linux/videodev2.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <signal.h>
#include <unistd.h>
#include <poll.h>
#include <errno.h>
static volatile sig_atomic_t done;
static void stop(int n){done=1;}
static int fd;
static void *frames[5];
static enum v4l2_buf_type type=V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
static void xio(unsigned long op,void*p){
 int r;
 do r=ioctl(fd,op,p);while(r<0&&errno==EINTR);
 if(r<0){perror("camera ioctl");exit(2);}
}
static void startcam(char *path){
 signal(SIGINT,stop);signal(SIGTERM,stop);
 fd=open(path,O_RDWR|O_CLOEXEC);
 if(fd<0){perror(path);exit(1);}
 struct v4l2_format f={.type=type};
 xio(VIDIOC_G_FMT,&f);
 if(f.fmt.pix_mp.pixelformat!=V4L2_PIX_FMT_SRGGB10||f.fmt.pix_mp.width!=1920||f.fmt.pix_mp.height!=1080||f.fmt.pix_mp.plane_fmt[0].bytesperline!=3840)exit(3);
 struct v4l2_requestbuffers req={.type=type,.memory=V4L2_MEMORY_MMAP,.count=5};
 xio(VIDIOC_REQBUFS,&req);
 if(req.count<3||req.count>5)exit(4);
 for(int i=0;i<req.count;i++){
 struct v4l2_plane p={};
 struct v4l2_buffer b={.type=type,.index=i,.memory=V4L2_MEMORY_MMAP,.length=1,.m.planes=&p};
 xio(VIDIOC_QUERYBUF,&b);
 if(p.length<sizeof raw)exit(5);
 frames[i]=mmap(NULL,p.length,PROT_READ|PROT_WRITE,MAP_SHARED,fd,p.m.mem_offset);
 if(frames[i]==MAP_FAILED)exit(6);
 xio(VIDIOC_QBUF,&b);
 }
 xio(VIDIOC_STREAMON,&type);
}
static int grab(void){
 while(!done){
 struct pollfd pfd={.fd=fd,.events=POLLIN};
 if(poll(&pfd,1,3000)<=0)return 0;
 struct v4l2_plane p={};
 struct v4l2_buffer b={.type=type,.memory=V4L2_MEMORY_MMAP,.length=1,.m.planes=&p};
 xio(VIDIOC_DQBUF,&b);
 int keep=!(b.sequence%2)&&p.bytesused>=sizeof raw&&!(b.flags&V4L2_BUF_FLAG_ERROR);
 if(keep)memcpy(raw,frames[b.index],sizeof raw);
 xio(VIDIOC_QBUF,&b);
 if(keep)return 1;
 }
 return 0;
}
