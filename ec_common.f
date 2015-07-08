c----------------------------------------------------------------------
c $Id: ec_common.f,v 1.152 2013/03/22 14:13:53 clemens Exp $
c----------------------------------------------------------------------
      module ec_common
c----------------------------------------------------------------------
c
      character(len=*), parameter :: version='0.3.6'
c
c unit numbers
      integer,parameter :: cfgfid=5
      integer,parameter :: insfid=20
      integer,parameter :: inffid=21
      integer,parameter :: intfid=22
      integer,parameter :: flgfid=23
      integer,parameter :: flxfid=24
      integer,parameter :: incfid=25
      integer,parameter :: calfid=26
      integer,parameter :: sccfid=27
      integer,parameter :: fccfid=28
      integer,parameter :: qccfid=29
      integer,parameter :: toafid=30
      integer,parameter :: polfid=31
      integer,parameter :: ff2fid=32
      integer,parameter :: outfid=33
      integer,parameter :: tstfid=34
c
c configuration buffer
      integer,parameter         :: MConf=512
      character(len=8),parameter:: sonprefix= 'soncal. '
      character(len=8),parameter:: coupprefix='coupcal.'
      character(len=8),parameter:: hygprefix= 'hygcal. '
      character(len=8),parameter:: co2prefix= 'co2cal. '
      character(len=8),parameter:: parprefix= 'par.    '
      character(len=8),parameter:: qc_prefix= 'qcconf. '
      character(len=8),parameter:: sccprefix= 'slowfmt.'
      character(len=8),parameter:: fccprefix= 'fastfmt.'
      character(len=255)        :: ConfTok(MConf),ConfVal(MConf)
      integer                   :: NConf
c slow values definitions
      integer,parameter :: spp=1,srh=2,stc=3
c turbulence values definitions
      integer,parameter :: nval=7
      integer,parameter ::
     &           ux=1,uy=2,uz=3,co2=4,h2o=5,ts=6,pres=7,
     &           diag_csat=8,diag_irga=9
      character(len=3),parameter::
     &  val(nval)=(/'ux_','uy_','uz_','co2','h2o','ts_','prs'/)
c
c
c prepropresscor tests definitions
      integer,parameter::
     &          spk=1 ,res=2 ,drp=3 ,lim=4 ,mom=5 ,dis=6 ,nst=7 ,lag=8
     &         ,chr=9 ,mad=10,fws=11,cot=12,bet=13,vst=14,ftu=15,srv=16
     &         ,cmx=17
      integer,parameter :: ntst=17
      character(len=3),parameter::
     &  tst(ntst)=(/'spk','res','drp','lim','mom','dis','nst','lag'
     &             ,'chr','mad','fws','cot','bet','vst','ftu','srv'
     &             ,'cmx'/)
c quality measures definitions
      integer,parameter :: nqm=27
      integer,parameter::
     &           qmnan=1,qmspk=2,qmebi=3,qmcon=4,qmskw=5,qmkrt=6
     &          ,qmtrs=7,qmvrn=8,qmred=9,qmrnu=10,qmrnv=11
     &          ,qmrns=12,qmlag=13,qmcsp=14,qmrat=15,qmmsp=16,qmfwd=17
     &          ,qmtrd=18,qmbdv=19,qmbpp=20,qmbpq=21,qmbpi=22,qmbpx=23
     &          ,qmvst=24,qmftu=25,qmsrv=26,qmcmx=27
      character(len=5),parameter::
     &  qmn(nqm)=(/'qmnan','qmspk','qmebi','qmcon','qmskw','qmkrt'
     &          ,'qmtrs','qmvrn','qmred','qmrnu','qmrnv'
     &          ,'qmrns','qmlag','qmcsp','qmrat','qmmsp','qmfwd'
     &          ,'qmtrd','qmbdv','qmbpp','qmbpq','qmbpi','qmbpx'
     &          ,'qmvst','qmftu','qmsrv','qmcmx'/)
c
c
c postprocessor tests definitions
      integer,parameter ::
     &           flt=1, flh=2 ,fle=3 ,flc=4
      integer, parameter :: nflx=4
      character(len=3),parameter::
     &  flx(nflx)=(/'tau','h_0','e_0','fc2'/)
      integer,parameter::
     &           mnw=1 ,itc=2 ,exs=3 ,fkm=4 ,exe=5
      integer,parameter :: npts=5
      character(len=3),parameter::
     &  pts(npts)=(/'mnw','itc','exs','fkm','exe'/)
c quality measures definitions
      integer,parameter :: nq2=7
      integer,parameter::
     &           qmmnw=1,qmitu=2,qmitw=3,qmitq=4,qmitt=5
     &          ,qmfkf=6,qmfkx=7
      character(len=5),parameter::
     &  q2n(nq2)=(/'qmmnw','qmitu','qmitw','qmitq','qmitt'
     &            ,'qmfkf','qmfkx'/)
c
c
c physical constants
      real, parameter ::
     &           cp = 1004.
     &          ,g = 9.81
     &          ,kappa = 0.4
     &          ,L_v = 2.50E6
     &          ,pnull= 100000.
     &          ,R_L = 287.
     &          ,omega=7.2921E-5      ! earth rotation frequence
     &          ,Pi=3.141592654
     &          ,deg2rad=Pi/180.
c
c
c----------------------------------------------------------------------
      contains
c----------------------------------------------------------------------
      character(len=512) function file(full)
c
c pretty-print filenames without path
c
      character(len=512) full
      if (index(full,'/').eq.0) then
        file=trim(full)
      else
        file=full((index(full,'/',.true.)+1):len_trim(full))
      endif
      end function file
c----------------------------------------------------------------------
      function unquote(full)
c
c remove quotes enclosing a string
c
      character*(*) full
      character*(len(full)) unquote,out
      character(len=1) qu
      integer i1,i2
      if (index(full,"'").eq.0.and.index(full,'"').eq.0) then
        out=trim(full)
      else
        if (index(full,"'").gt.0) then
          qu="'"
        else
          qu='"'
        endif
        i1=index(full,qu)+1
        if (index(full(1:len_trim(full)),qu).gt.0) then
          i2=index(full,qu,.true.)-1
          out=full(i1:i2)
        else
          out=trim(full)
        endif
      endif
      unquote=out
      end function unquote
c
c----------------------------------------------------------------------
      function upcase(str)
c
c convert string to uppercase
c
      character*(*) :: str
      character*(len(str)):: upcase
      integer :: i,a
      upcase=str
      do i=1,len(str)
        a=iachar(str(i:i))
        if (a.ge.97.and.a.lt.123) upcase(i:i) = achar(a-32)
      enddo
      end function upcase
c
c----------------------------------------------------------------------
      subroutine conf2buf(confunit) ! => nconf,conftok,confval
c----------------------------------------------------------------------
c     routine to read configutaion into buffer array
c     in : confunit (file unit)              : int
! c     out: nconf (# configration statements) : int
! c          conftok (configuration tokens)    : char*(*)
! c          confval (config value strings)    : char*(*)
c----------------------------------------------------------------------
      implicit none
c
      integer         confunit
c
      integer         minc,iinc
      parameter       (minc=2)
      integer         i,kindex,iostat
      integer         incunit(minc)
      character*1024  line
      character*512   tokline, valline, dumstring
      character*255   parmdir
      character*255   incfile(minc)
      character*1     cmtchar
      data            cmtchar /'#'/
c
c     clear arrays
      do i = 1,mconf
        conftok(i)=''
        confval(i)=''
      enddo
      nconf=0
      do i = 1,minc
        incunit(i)=0
        incfile(i)=''
      enddo
      iinc=1
      incunit(1)=confunit
      incfile(1)='-'
c
      write(*,*) cmtchar,'------8<-----------------------------'
c
c     read the data
      do while (iinc.gt.0)
c      after reading the main config process included files
       if (iinc.gt.1) then
         iostat=0
         dumstring=''
         if (len_trim(parmdir) .gt. 0) then
           dumstring = trim(parmdir)//'/'//trim(incfile(iinc))
         endif
         open(incunit(iinc),file=dumstring, status='old', iostat=iostat)
         if (iostat .ne. 0) then
           write(*,*) 'ERROR: include file not found ',trim(dumstring)
           stop
         else
           write(*,*) cmtchar,
     &                     'INFO: reading include file ',trim(dumstring)
         endif
       endif
c
c      process the input
       iostat=0
       do while (iostat.eq.0)
        read (incunit(iinc),'(a)',iostat=iostat) line
        if (iostat.eq.0) then
c
c         strip old-style pre/postprocessor prefix
          kindex=index(line,'//$')
          if (kindex.gt.1) then
            line(kindex:len_trim(line)-3)
     &        =line(kindex+3:len_trim(line))//'   '
          else if (kindex.eq.1) then
            line=line(4:len_trim(line))//'   '
          endif
c
c         strip comments
          kindex=index(line,cmtchar)
          if (kindex.gt.1) then
            line=line(:kindex-1)
          elseif (kindex.eq.1) then
            line=''
          endif
c         strip old-sytle main-config comments
          kindex=index(line,'//')
          if (kindex.gt.1) then
            line=line(:kindex-1)
          elseif (kindex.eq.1) then
            line=''
          endif
c
c         only process non-empty lines
          if (len_trim(line).gt.0) then
c         find the equality sign
!             print *,'>',trim(line),'<'
            kindex = index(line, '=')
!             print *,'>=<',kindex
            if (kindex .eq. 0) then
                write(*,*) cmtchar,
     &                     'warning: no equality sign found in ', line
                write(*,*) cmtchar,
     &                     'assuming an empty line'
            else
c              split into token and value
!             print *,'>',line(:kindex-1),'||',line(kindex+1:),'<'
               tokline=trim(line(:kindex-1))
               tokline=unquote(tokline)
               valline=trim(line(kindex+1:))
               valline=unquote(valline)
!             print *,'>',trim(tokline),'||',trim(valline),'<'
c              put into buffer
               nconf=nconf+1
               conftok(nconf)=trim(tokline)
               confval(nconf)=trim(valline)
c              remember includes and where the are stored
               tokline=upcase(tokline)
               if (trim(tokline).eq.upcase('parmdir')) then
                 parmdir = trim(valline)
                 write (*,*) trim(conftok(nconf)),' == '
     &                      ,trim(confval(nconf))
               else if(trim(tokline).eq.upcase('include')) then
                 if (iinc.ge.2) then
                   write (*,*) 'ERROR: includes not allowed ',
     &                         'in included files:',trim(incfile(iinc))
                   stop
                 else
                   iinc=iinc+1
                   incfile(iinc) = trim(valline)
                   incunit(iinc) = incfid
!                    write (*,*) 'info: including :',trim(incfile(iinc))
                   exit
                 endif
               else
                 write (*,*) trim(conftok(nconf)),' = '
     &                      ,trim(confval(nconf))
               endif
            endif
          endif
        else
          close(incunit(iinc))
          write (*,*) cmtchar,
     &                'info: end of include :',trim(incfile(iinc))
          iinc=iinc-1
        endif
       enddo
      enddo
c
      write(*,*) cmtchar,'------8<-----------------------------'
c
      end subroutine conf2buf
c
c
c----------------------------------------------------------------------
      subroutine getcalconfig(calfile,path,prefix,calpar,calval)
      use ec_nan
      implicit none
      character(len=*),intent(in) :: calfile,path
      character (len=*),intent(in):: prefix
      character (len=*),intent(in):: calpar
      real, intent(out)           :: calval
      character (len=1024)        :: iline,inam,filename
      character (len=512)         :: string
      character (len=32)          :: token,pattern
      integer                     :: iconf,iostat,iotmp
      real                        :: value
      calval=nan
c read from command buffer (if filename empty) or file
      if (calfile.ne.'-') then
       filename=trim(path)//'/'//trim(calfile)
       open (calfid,file=trim(filename),status='old',iostat=iostat)
c if found use file else use defaults
       if (iostat.eq.0) then
        print *,'using calibration file ',trim(calfile)
        do while (iostat.eq.0)
          read (calfid,'(a)',iostat=iostat) iline
c ignore comment lines and EOF
          if (iostat.eq.0.and.index(iline,'!').ne.1) then
c strip appended comments
            if (index(iline,'!').gt.1)
     &        iline=iline(1:index(iline,'!')-1)
            do while (iline(1:1).eq.' '.and.len_trim(iline).gt.1)
              iline=iline(2:len_trim(iline))
            enddo
            if (len_trim(iline).gt.0
     &         .and. index(iline,' ').lt.len_trim(iline)) then
              inam=iline((index(trim(iline),' ',.true.)+1)
     &                   :len_trim(iline))
              read (iline(1:(index(iline,' ')-1)),*) value
!               print *,index(trim(iline),' ',.true.)+1,len_trim(iline)
!      &               ,trim(inam),value
              if (trim(inam).eq.trim(calpar)) then
                calval=value
              endif
            endif
          endif
        enddo
       endif
       close(calfid)
c read from command buffer
      else
       do iconf=1,nconf
         token=upcase(conftok(iconf))
         pattern=upcase(trim(prefix)//trim(calpar))
         string=trim(confval(iconf))
         if (trim(token).eq.trim(pattern)) then
           read (string,*,iostat=iotmp) value
           if (iotmp.eq.0) then
             calval=value
           else
             write (*,*) 'ERROR: failed to convert '//
     &          'calibration value "'//trim(token)//
     &          '" :"'//trim(string)//'"'
           endif
         endif
       enddo
      endif
      if (isnan(calval)) then
        print *,'WARNING: Calibration value "'//trim(calpar)//
     &          '" not found in '//trim(calfile)
      endif
      end subroutine getcalconfig
c
c----------------------------------------------------------------------
c
      logical function direxist(path,halt)
      character(len=*),intent(in) :: path
      logical,intent(in),optional :: halt
      integer                     :: iostat
      logical                     :: result,really
c
c     default for optional parameter
      really=.false.
      if (present(halt)) then
        really=halt
      endif
c
      open (tstfid,file=trim(path)//'/.dir.tmp',iostat=iostat)
      if (iostat.ne.0) then
        if (really) then
          write (0,*) 'ERROR: directory missing or not writable'
     &              //':'//trim(path)
          stop
        endif
        result=.false.
      else
        result=.true.
      endif
      close (tstfid,status='delete')
      direxist=result
      end function direxist
c
c
c----------------------------------------------------------------------
      end module ec_common
