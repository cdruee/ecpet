      module ec_ecpack
      implicit none
      include 'parcnst-2.5.20.inc'

      INTEGER M, Mok(NNMax), DiagFlag(NMaxDiag)
      REAL*8  Mean(NNMax), dMean(NNMax),
     &        Cov(NNMax,NNMax), dCov(NNMax,NNMax),
     &        Std(NNMax),dStd(NNMax),
     &        Struct(NNMax,NNMax), dStruct(NNMax,NNMax),
     &        Phys(NMaxPHys), dPhys(NMaxPhys), R, dR

      contains

      end module ec_ecpack

