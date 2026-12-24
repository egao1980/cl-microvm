(defsystem "cl-microvm-packager"
  :version "0.1.1"
  :description "Pack a project .asd and its GHCR closure into a cl-microvm image."
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ("cl-repository-client"
               (:version "process-protocol" "0.4.2")
               (:version "process-backend-uiop" "0.3.5"))
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "emit"))
  :in-order-to ((test-op (test-op "cl-microvm-packager/tests"))))

(defsystem "cl-microvm-packager/tests"
  :depends-on ("cl-microvm-packager" (:version "process-protocol" "0.4.2") (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :pathname "tests"
  :components ((:file "emit-test"))
  :perform (test-op (op c)
             (unless (symbol-call :rove :run c)
               (error "tests failed for ~A" (component-name c)))))
