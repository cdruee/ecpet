c**********************************************************************
      module ec_foot
      use ec_common, only: kappa
      use nswc_routines

      contains
c----------------------------------------------------------------------
c Footprint integration
c
      subroutine int_phi(xp,yp,np,dd,z,sigv,u,ust,Lst,in,xmax)
      implicit none
      real, intent(in)::xp(:),yp(:),dd
      integer,intent(in)::np
      real, intent(in)::z,sigv,u,ust,Lst
      real, intent(out)::in,xmax
      real:: x,y,xr(np),yr(np),alpha,x0,y0,dx,phi,level
      integer :: i,j,l,m,ix,iy,ex,ey,nx,ny,nd
      double precision :: id,ic,vd
      real, parameter :: pi=3.141593,deg2rad=3.141593/180.
      logical :: adapt=.true.
c rotate polygon
      adapt=.false.
      entry int_phi_stab(xp,yp,np,dd,z,sigv,u,ust,Lst,in,xmax)
      print *,'adapt = ',adapt
      alpha=deg2rad*(-dd)
      xr=0.
      yr=0.
      do i=1,np
        xr(i)= cos(alpha)*yp(i)+sin(alpha)*xp(i)
        yr(i)=-sin(alpha)*yp(i)+cos(alpha)*xp(i)
!         print *,xr(i),yr(i),' rot'
      enddo
c call model to fin out maximum position
      call phi_km(0.,0.,z,sigv,u,ust,Lst,phi,xmax)
!       print *,'xmax',xmax
      if (adapt) then
        level=0.99
        nd=9999
        dx=xmax*(1./6.)
      else
        nd=750
        dx=125.*xmax/real(nd)
      endif
      print *,'dx=',dx
      ix=0
      x0=0.
      ex=nd
      nx=ex-ix
      id=0.D0
      ic=0.D0
      do i=1,nx
c laterally integrate only within +/- 3 sigma
        ey=ceiling(3.*real(i)*sigv/u)
        iy=-ey
        y0=dx*real(iy)+dx/2.
        ny=ey-iy
        do j=1,ny
          x=x0+dx*float(i-1)
          y=y0+dx*float(j-1)
          call locpt (x,y,xr,yr,np,l,m)
          if (adapt) then
c call model everywhere to integrate complete footprint
            call phi_km(x,y,z,sigv,u,ust,Lst,phi,xmax)
            vd=dble(phi)*dble(dx**2)
            if (l.ge.0) then
              id=id+vd
            endif
            ic=ic+vd
          else
c call model only inside polygon
            if (l.ge.0) then
!               print *,x,y,'1.',' mask'
              call phi_km(x,y,z,sigv,u,ust,Lst,phi,xmax)
              vd=dble(phi)*dble(dx**2)
              id=id+vd
!               print *,x,y,real(vd),' foot',real(id)
            else
!               print *,x,y,'O.',' foot',real(id)
!               print *,x,y,'O.',' mask'
            endif
          endif
        enddo
        if (x.gt.maxval(xr).or.(adapt.and.ic.ge.level)) exit
      enddo
      in=real(id)
      print *,i,ic,id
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
!        print *,'phi_c,phi_m',phi_c,phi_m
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
