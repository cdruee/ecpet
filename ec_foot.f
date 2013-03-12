c**********************************************************************
      module ec_foot
      use ec_common, only: kappa
      use nswc_routines

      contains
c----------------------------------------------------------------------
c Footprint integration
c
      subroutine int_phi(nsrc,xp,yp,np,dd,z,sigv,u,ust,Lst,in,xmax)
      implicit none
      real, intent(in)::xp(:,:),yp(:,:),dd
      integer,intent(in)::np(:),nsrc
      real, intent(in)::z,sigv,u,ust,Lst
      real, intent(out)::in(nsrc),xmax
      real:: x,y,xr(nsrc,maxval(np(1:nsrc))),yr(nsrc,maxval(np(1:nsrc)))
      real:: alpha,x0,y0,dx,phi,level
      integer :: verb=1
      integer :: i,j,l,m,ix,iy,is,ex,ey,nx,ny,nd
      double precision :: id(nsrc),ic,vd
      real, parameter :: pi=3.141593,deg2rad=3.141593/180.
      logical :: adapt=.true.
c rotate polygons
      alpha=deg2rad*(-dd)
      xr=0.
      yr=0.
      do is=1,nsrc
       do i=1,np(is)
        xr(is,i)= cos(alpha)*yp(is,i)+sin(alpha)*xp(is,i)
        yr(is,i)=-sin(alpha)*yp(is,i)+cos(alpha)*xp(is,i)
        if (verb.ge.5) write(*,*) xr(is,i),yr(is,i),' rot'
       enddo
      enddo
c call model to find out maximum position
      call phi_km(0.,0.,z,sigv,u,ust,Lst,phi,xmax)
      if (verb.ge.4) write(*,*) 'xmax',xmax
c intagrate over at most 99% of the footprint
      level=0.99
c limit to 1000 integration intervals
      nd=9999
c 1/6th of the xmax distance was the minimal step
c that alays reached 99% for the test dataset
      dx=xmax*(1./6.)
      if (verb.ge.5) write(*,*) 'dx=',dx
      ix=0
      x0=0.
      ex=nd
      nx=ex-ix
c reset integrals
      id=0.D0
      ic=0.D0
      do i=1,nx
c laterally integrate only within +/- 3 sigma
        ey=ceiling(3.*real(i)*sigv/u)
c limit width to twice the lenght of the integration area        
        ey=min(ex,ey)
        iy=-ey
        y0=dx*real(iy)+dx/2.
        ny=ey-iy
c verbosity removed for speed
c        
c        if (verb.ge.5) then
c debug output always.
c          write(0,*) "row ",i,ny        
c          call flush()
c        else if (verb.ge.4) then
c debug output at 1,2,3,...,10,20,30,...
c          if (mod(i,10**int(log10(float(i)))).eq.0) then
c            write(0,*) "row ",i,ny
c            call flush()
c          endif
c        endif
c          
        do j=1,ny
c calculate position
          x=x0+dx*float(i-1)
          y=y0+dx*float(j-1)
c call model everywhere to integrate complete footprint
          call phi_km(x,y,z,sigv,u,ust,Lst,phi,xmax)
c verbosity removed for speed
c          if (verb.ge.5) then
c            write(*,*) i,j,x,y,"phi_km=",phi
c            call flush()
c          endif
          vd=dble(phi)*dble(dx**2)
c loop sources
          do is=1,nsrc
            call locpt (x,y,xr(is,1:np(is)),yr(is,1:np(is)),np(is),l,m)
            if (l.ge.0) then
c integrate id inside polygon
              id(is)=id(is)+vd
c verbosity removed for speed
c              if (verb.ge.5) write(*,*) x,y,real(vd),' foot',real(id)
            else
c verbosity removed for speed
c              if (verb.ge.5) write(*,*) x,y,'O.',' mask'
            endif
          enddo
c integrate ic everywhere
          ic=ic+vd
        enddo
c exit loop if we are outside the polygon
c or ...% of the footprint have been integrated
        if (x.gt.maxval(xr).or.ic.ge.level) exit
      enddo
      in=real(id)
      if (verb.ge.5) then
        write(*,*) i,ic,id
c verbosity removed for speed
c        call flush()
      endif
      end subroutine int_phi
c
c----------------------------------------------------------------------
c Footprint Model by Korman & Meixner
c
      subroutine phi_km(x,y,z,sigv,u,ust,Lst,phi,xmax)
      implicit none
      real, intent(in)::x,y,z,sigv,u,ust,Lst
      real, intent(out)::phi,xmax
      double precision :: phi_c,phi_m,kk,m,n,r,mu,ka,uu,xi,fxz,dy
      double precision :: gamma,sigma
      double precision, parameter :: pi=3.141593
      if (Lst.ge.0.) then
        phi_c=1.+5.0*(z/Lst)
        phi_m=1.+5.0*(z/Lst)
      else
        phi_c=(1.-16.0*(z/Lst))**(-1./2.)
        phi_m=(1.-16.0*(z/Lst))**(-1./4.)
      endif
      kk=kappa*ust*z/phi_c
      m=(ust*phi_m)/(kappa)
      if (Lst.ge.0.) then
        n=1./(1.+5.0*(z/Lst))
      else
        n=(1.-24.0*(z/Lst))/(1.-16.0*(z/Lst))
      endif
      r=2.+m-n
      mu=(1.+m)/r
      ka=kk/(z**n)
      uu=u/(z**m)
      xi=uu*(z**r)/((r**2)*ka)
      if (x.gt.0) then
        gamma=exp(dble(lngamma(real(mu))))
        fxz=(1./gamma)*((xi**mu)/(x**(1+mu)))*exp(-xi/x)
        sigma=sigv*x/u
        dy=(1./(sqrt(2.*pi)*sigma))*exp(-(y**2)/(2.*(sigma**2)))
      else
        fxz=0.
        dy=0.
      endif
      phi=fxz*dy
      xmax=r*xi/(2.*r+1)
      end subroutine
c----------------------------------------------------------------------
      real function lngamma(z)
      implicit none
      real, intent (in) :: z
      integer :: i
      double precision :: bracket,fac,zz
      double precision, parameter :: 
     &  coef(6)= (/76.18009172947146d0,
     &            -86.50532032941677d0,
     &            24.01409824083091d0,
     &            -1.231739572450155d0,
     &            .1208650973866179d-2,
     &            -.5395239384953d-5/),
     &  sqrt2pi=  2.5066282746310005d0,
     &  y=        5.0d0
c     formula and coefficients are taken from the book
c     "Numerical recipes in Fortran 77"
      zz=z-1.
      fac=zz+y+0.5d0
      bracket=1.000000000190015d0
      do i=1,6
        bracket=bracket+coef(i)/(zz+dble(i))
      enddo
      lngamma=(zz+0.5d0)*log(fac)-fac+log(sqrt2pi*bracket)
      end function lngamma
c----------------------------------------------------------------------
      end module ec_foot
