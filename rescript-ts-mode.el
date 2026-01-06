;;; rescript-ts-mode.el --- Tree-sitter support for ReScript -*- lexical-binding: t; -*-

;; Copyright (C) 2025

;; Author: Manuel Vazquez Acosta
;; Version: 0.1.0
;; Keywords: languages rescript tree-sitter
;; URL: https://github.com/mvaled/rescript-ts-mode
;; Package-Requires: ((emacs "29.1"))

;; This file is not part of GNU Emacs.

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; This package provides a major mode for editing ReScript files using
;; tree-sitter for syntax highlighting, indentation, and navigation.
;;
;; Features:
;; - Syntax highlighting via tree-sitter
;; - Smart indentation
;; - Imenu support for functions, types, and modules
;; - Navigation with beginning-of-defun and end-of-defun
;;
;; The tree-sitter grammar is available at:
;; https://github.com/rescript-lang/tree-sitter-rescript

;;; Code:

(require 'treesit)
(eval-when-compile (require 'rx))

(declare-function treesit-parser-create "treesit.c")
(declare-function treesit-node-type "treesit.c")
(declare-function treesit-node-child-by-field-name "treesit.c")
(declare-function treesit-node-text "treesit.c")

;;; Customization

(defgroup rescript-ts nil
  "Major mode for editing ReScript with tree-sitter."
  :group 'languages
  :prefix "rescript-ts-")

(defcustom rescript-ts-mode-indent-offset 2
  "Number of spaces for each indentation level in `rescript-ts-mode'."
  :type 'integer
  :safe 'integerp
  :group 'rescript-ts)

;;; Syntax table

(defvar rescript-ts-mode--syntax-table
  (let ((table (make-syntax-table)))
    ;; Operators
    (modify-syntax-entry ?+ "." table)
    (modify-syntax-entry ?- "." table)
    (modify-syntax-entry ?* "." table)
    (modify-syntax-entry ?/ ". 124" table)
    (modify-syntax-entry ?& "." table)
    (modify-syntax-entry ?| "." table)
    (modify-syntax-entry ?^ "." table)
    (modify-syntax-entry ?! "." table)
    (modify-syntax-entry ?< "." table)
    (modify-syntax-entry ?> "." table)
    (modify-syntax-entry ?~ "." table)
    (modify-syntax-entry ?@ "." table)
    (modify-syntax-entry ?= "." table)
    ;; Strings
    (modify-syntax-entry ?\" "\"" table)
    (modify-syntax-entry ?\` "\"" table)
    (modify-syntax-entry ?\' "_" table)
    ;; Comments
    (modify-syntax-entry ?\n ">" table)
    (modify-syntax-entry ?* ". 23b" table)
    ;; Underscores in identifiers
    (modify-syntax-entry ?_ "_" table)
    table)
  "Syntax table for `rescript-ts-mode'.")

;;; Font-lock

(defvar rescript-ts-mode--keywords
  '("and" "as" "assert" "async" "await" "catch" "constraint"
    "downto" "else" "exception" "export" "external" "for"
    "if" "import" "in" "include" "lazy" "let" "module" "mutable"
    "of" "open" "private" "rec" "switch" "to" "try" "type"
    "unpack" "when" "while" "with")
  "ReScript keywords for font-lock.")

(defvar rescript-ts-mode--font-lock-settings
  (treesit-font-lock-rules
   :language 'rescript
   :feature 'comment
   '((comment) @font-lock-comment-face)

   :language 'rescript
   :feature 'string
   '((string) @font-lock-string-face
     (template_string) @font-lock-string-face
     (character) @font-lock-string-face)

   :language 'rescript
   :feature 'escape-sequence
   :override t
   '((escape_sequence) @font-lock-escape-face)

   :language 'rescript
   :feature 'keyword
   `([,@rescript-ts-mode--keywords] @font-lock-keyword-face)

   :language 'rescript
   :feature 'constant
   '([(true) (false)] @font-lock-constant-face
     (unit) @font-lock-constant-face)

   :language 'rescript
   :feature 'number
   '((number) @font-lock-number-face)

   :language 'rescript
   :feature 'type
   '((type_identifier) @font-lock-type-face
     (unit_type) @font-lock-type-face)

   :language 'rescript
   :feature 'constructor
   '((variant_identifier) @font-lock-type-face
     (polyvar_identifier) @font-lock-type-face)

   :language 'rescript
   :feature 'module
   '((module_identifier) @font-lock-constant-face)

   :language 'rescript
   :feature 'function
   '((let_binding
      pattern: (value_identifier) @font-lock-function-name-face
      body: (function))
     (call_expression
      function: (value_identifier) @font-lock-function-call-face)
     (call_expression
      function: (value_identifier_path
                 (value_identifier) @font-lock-function-call-face :anchor)))

   :language 'rescript
   :feature 'property
   '((property_identifier) @font-lock-property-use-face
     (record_field (property_identifier) @font-lock-property-name-face)
     (record_type_field (property_identifier) @font-lock-property-name-face))

   :language 'rescript
   :feature 'variable
   '((value_identifier) @font-lock-variable-use-face)

   :language 'rescript
   :feature 'decorator
   '((decorator_identifier) @font-lock-preprocessor-face
     (extension_identifier) @font-lock-preprocessor-face)

   :language 'rescript
   :feature 'jsx
   '((jsx_identifier) @font-lock-function-call-face
     (jsx_attribute (property_identifier) @font-lock-constant-face))

   :language 'rescript
   :feature 'operator
   '(["->" "|>" ":>" "=>" "=" "==" "===" "!=" "!==" "<" ">" "<=" ">="
      "+" "-" "+." "-." "*" "*." "/" "/." "&&" "||" "..." ".." "~"
      "@" "::" "|" "&" "?" "!"] @font-lock-operator-face)

   :language 'rescript
   :feature 'bracket
   '((["(" ")" "[" "]" "{" "}" "<" ">"]) @font-lock-bracket-face)

   :language 'rescript
   :feature 'delimiter
   '((["," "." ";" ":"]) @font-lock-delimiter-face))
  "Tree-sitter font-lock settings for ReScript.")

;;; Indentation

(defvar rescript-ts-mode--indent-rules
  `((rescript
     ;; Top-level
     ((parent-is "source_file") column-0 0)

     ;; Closing brackets align with opening line
     ((node-is ")") parent-bol 0)
     ((node-is "]") parent-bol 0)
     ((node-is "}") parent-bol 0)
     ((node-is ">") parent-bol 0)

     ;; Comments
     ((parent-is "comment") prev-adaptive-prefix 0)

     ;; Block contents
     ((parent-is "block") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "switch_body") parent-bol rescript-ts-mode-indent-offset)

     ;; Switch cases
     ((node-is "switch_match") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "switch_match") parent-bol rescript-ts-mode-indent-offset)

     ;; Function bodies
     ((parent-is "function") parent-bol rescript-ts-mode-indent-offset)

     ;; Let bindings
     ((parent-is "let_binding") parent-bol rescript-ts-mode-indent-offset)

     ;; Records and objects
     ((parent-is "record") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "object") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "record_type") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "object_type") parent-bol rescript-ts-mode-indent-offset)

     ;; Arrays, lists, tuples
     ((parent-is "array") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "list") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "tuple") parent-bol rescript-ts-mode-indent-offset)

     ;; Type definitions
     ((parent-is "variant_type") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "type_binding") parent-bol rescript-ts-mode-indent-offset)

     ;; Module declarations
     ((parent-is "module_binding") parent-bol rescript-ts-mode-indent-offset)

     ;; Arguments and parameters
     ((parent-is "arguments") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "formal_parameters") parent-bol rescript-ts-mode-indent-offset)

     ;; Binary and pipe expressions
     ((parent-is "binary_expression") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "pipe_expression") parent-bol rescript-ts-mode-indent-offset)

     ;; Control flow
     ((parent-is "if_expression") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "try_expression") parent-bol rescript-ts-mode-indent-offset)

     ;; JSX
     ((parent-is "jsx_element") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "jsx_opening_element") parent-bol rescript-ts-mode-indent-offset)
     ((node-is "jsx_closing_element") parent-bol 0)
     ((parent-is "jsx_self_closing_element") parent-bol rescript-ts-mode-indent-offset)
     ((parent-is "jsx_expression") parent-bol rescript-ts-mode-indent-offset)

     ;; Ternary
     ((parent-is "ternary_expression") parent-bol rescript-ts-mode-indent-offset)

     ;; Fallback
     (no-node parent-bol 0)))
  "Tree-sitter indentation rules for ReScript.")

;;; Navigation

(defvar rescript-ts-mode--defun-type-regexp
  (rx bos (or "let_declaration"
              "type_declaration"
              "module_declaration"
              "exception_declaration"
              "external_declaration")
      eos)
  "Regexp matching definition node types in ReScript.")

(defun rescript-ts-mode--defun-name (node)
  "Return the name of the definition NODE."
  (let ((node-type (treesit-node-type node)))
    (pcase node-type
      ("let_declaration"
       (when-let ((binding (treesit-node-child-by-field-name node "binding")))
         (when-let ((pattern (treesit-node-child-by-field-name binding "pattern")))
           (treesit-node-text pattern t))))
      ("type_declaration"
       (when-let ((binding (treesit-node-child-by-field-name node "binding")))
         (when-let ((name (treesit-node-child-by-field-name binding "name")))
           (treesit-node-text name t))))
      ("module_declaration"
       (when-let ((binding (treesit-node-child-by-field-name node "binding")))
         (when-let ((name (treesit-node-child-by-field-name binding "name")))
           (treesit-node-text name t))))
      ("exception_declaration"
       (when-let ((name (treesit-node-child-by-field-name node "name")))
         (treesit-node-text name t)))
      ("external_declaration"
       (when-let ((name (treesit-node-child-by-field-name node "name")))
         (treesit-node-text name t))))))

(defvar rescript-ts-mode--sentence-nodes
  '("let_declaration"
    "type_declaration"
    "module_declaration"
    "exception_declaration"
    "external_declaration"
    "expression_statement"
    "open_statement"
    "include_statement")
  "Node types that constitute a sentence in ReScript.")

(defvar rescript-ts-mode--sexp-nodes
  '("expression"
    "pattern"
    "array"
    "list"
    "record"
    "tuple"
    "function"
    "block"
    "string"
    "template_string"
    "number"
    "value_identifier"
    "type_identifier"
    "variant"
    "true"
    "false"
    "unit"
    "jsx_element"
    "jsx_self_closing_element")
  "Node types that constitute an sexp in ReScript.")

;;; Imenu

(defun rescript-ts-mode--function-p (node)
  "Return non-nil if NODE is a function definition."
  (when-let ((binding (treesit-node-child-by-field-name node "binding")))
    (when-let ((body (treesit-node-child-by-field-name binding "body")))
      (string= (treesit-node-type body) "function"))))

;;; Mode definition

;;;###autoload
(define-derived-mode rescript-ts-mode prog-mode "ReScript"
  "Major mode for editing ReScript files, powered by tree-sitter.

\\{rescript-ts-mode-map}"
  :group 'rescript-ts
  :syntax-table rescript-ts-mode--syntax-table

  (unless (treesit-ready-p 'rescript)
    (error "Tree-sitter grammar for ReScript is not available"))

  (treesit-parser-create 'rescript)

  ;; Comments
  (setq-local comment-start "// ")
  (setq-local comment-end "")
  (setq-local comment-start-skip "\\(?://+\\|/\\*+\\)\\s *")
  (setq-local comment-multi-line t)

  ;; Electric
  (setq-local electric-indent-chars
              (append "{}():;,<>" electric-indent-chars))

  ;; Indentation
  (setq-local treesit-simple-indent-rules rescript-ts-mode--indent-rules)

  ;; Font-lock
  (setq-local treesit-font-lock-settings rescript-ts-mode--font-lock-settings)
  (setq-local treesit-font-lock-feature-list
              '((comment)
                (keyword string)
                (constant type constructor module decorator number)
                (function variable property operator jsx bracket delimiter escape-sequence)))

  ;; Navigation
  (setq-local treesit-defun-type-regexp rescript-ts-mode--defun-type-regexp)
  (setq-local treesit-defun-name-function #'rescript-ts-mode--defun-name)

  ;; Things for navigation
  (setq-local treesit-thing-settings
              `((rescript
                 (sexp ,(rx-to-string `(or ,@rescript-ts-mode--sexp-nodes)))
                 (sentence ,(rx-to-string `(or ,@rescript-ts-mode--sentence-nodes)))
                 (text ,(rx-to-string '(or "comment" "string" "template_string"))))))

  ;; Imenu
  (setq-local treesit-simple-imenu-settings
              `(("Function" "\\`let_declaration\\'" rescript-ts-mode--function-p nil)
                ("Type" "\\`type_declaration\\'" nil nil)
                ("Module" "\\`module_declaration\\'" nil nil)
                ("Exception" "\\`exception_declaration\\'" nil nil)))

  (treesit-major-mode-setup))

;; Indicate that rescript-ts-mode is derived from rescript-mode for compatibility
(derived-mode-add-parents 'rescript-ts-mode '(rescript-mode))

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.resi?\\'" . rescript-ts-mode))

(provide 'rescript-ts-mode)
;;; rescript-ts-mode.el ends here
