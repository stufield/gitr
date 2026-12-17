# `gitr_checkout()` checks out a file when asked

    Code
      gitr_checkout(file = "DESCRIPTION")
    Output
      Running git -c core.quotePath=false ls-files 
      Running git -c core.quotePath=false diff --name-only -- DESCRIPTION 
      Running git checkout -- DESCRIPTION 
      Updated 0 paths from the index

---

    Code
      gitr_checkout(file = files)
    Output
      Running git -c core.quotePath=false ls-files 
      Running git -c core.quotePath=false diff --name-only -- NAMESPACE DESCRIPTION NEWS.md README.Rmd 
      Running git checkout -- NAMESPACE DESCRIPTION NEWS.md README.Rmd 
      Updated 4 paths from the index

