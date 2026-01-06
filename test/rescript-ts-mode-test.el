;;; rescript-ts-mode-test.el --- Tests for rescript-ts-mode -*- lexical-binding: t; -*-

;;; Commentary:

;; Tests for rescript-ts-mode using ERT.

;;; Code:

(require 'test-helper)

;;; Mode activation tests

(ert-deftest rescript-ts-mode-test-mode-name ()
  "Test that mode name is correct."
  (skip-unless (treesit-ready-p 'rescript t))
  (let ((buf (rescript-ts-mode-test-buffer "let x = 1")))
    (unwind-protect
        (with-current-buffer buf
          (should (eq major-mode 'rescript-ts-mode))
          (should (string= mode-name "ReScript")))
      (kill-buffer buf))))

(ert-deftest rescript-ts-mode-test-comment-syntax ()
  "Test that comment syntax is set correctly."
  (skip-unless (treesit-ready-p 'rescript t))
  (let ((buf (rescript-ts-mode-test-buffer "")))
    (unwind-protect
        (with-current-buffer buf
          (should (string= comment-start "// "))
          (should (string= comment-end "")))
      (kill-buffer buf))))

;;; Indentation tests

(ert-deftest rescript-ts-mode-test-indent-offset-default ()
  "Test that default indent offset is 2."
  (should (= rescript-ts-mode-indent-offset 2)))

(ert-deftest rescript-ts-mode-test-indent-record ()
  "Test indentation of record fields."
  (skip-unless (treesit-ready-p 'rescript t))
  (let ((buf (rescript-ts-mode-test-buffer "let user = {\n  name: \"test\",\n}")))
    (unwind-protect
        (with-current-buffer buf
          (goto-char (point-min))
          (forward-line 1)
          (should (= (current-indentation) 2)))
      (kill-buffer buf))))

;;; Font-lock tests

(ert-deftest rescript-ts-mode-test-font-lock-features ()
  "Test that font-lock feature list is set."
  (skip-unless (treesit-ready-p 'rescript t))
  (let ((buf (rescript-ts-mode-test-buffer "")))
    (unwind-protect
        (with-current-buffer buf
          (should treesit-font-lock-feature-list)
          (should (member 'comment (car treesit-font-lock-feature-list)))
          (should (member 'keyword (cadr treesit-font-lock-feature-list))))
      (kill-buffer buf))))

;;; Imenu tests

(ert-deftest rescript-ts-mode-test-imenu-settings ()
  "Test that imenu settings are configured."
  (skip-unless (treesit-ready-p 'rescript t))
  (let ((buf (rescript-ts-mode-test-buffer "")))
    (unwind-protect
        (with-current-buffer buf
          (should treesit-simple-imenu-settings)
          (should (assoc "Function" treesit-simple-imenu-settings))
          (should (assoc "Type" treesit-simple-imenu-settings))
          (should (assoc "Module" treesit-simple-imenu-settings)))
      (kill-buffer buf))))

;;; Navigation tests

(ert-deftest rescript-ts-mode-test-defun-type-regexp ()
  "Test that defun type regexp is set."
  (skip-unless (treesit-ready-p 'rescript t))
  (let ((buf (rescript-ts-mode-test-buffer "")))
    (unwind-protect
        (with-current-buffer buf
          (should treesit-defun-type-regexp)
          (should (string-match-p treesit-defun-type-regexp "let_declaration"))
          (should (string-match-p treesit-defun-type-regexp "type_declaration"))
          (should (string-match-p treesit-defun-type-regexp "module_declaration")))
      (kill-buffer buf))))

;;; Syntax table tests

(ert-deftest rescript-ts-mode-test-syntax-table ()
  "Test that syntax table is set up correctly."
  (should rescript-ts-mode--syntax-table)
  (should (syntax-table-p rescript-ts-mode--syntax-table)))

;;; Keywords tests

(ert-deftest rescript-ts-mode-test-keywords ()
  "Test that keywords list is populated."
  (should rescript-ts-mode--keywords)
  (should (member "let" rescript-ts-mode--keywords))
  (should (member "type" rescript-ts-mode--keywords))
  (should (member "module" rescript-ts-mode--keywords))
  (should (member "switch" rescript-ts-mode--keywords)))

(provide 'rescript-ts-mode-test)
;;; rescript-ts-mode-test.el ends here
