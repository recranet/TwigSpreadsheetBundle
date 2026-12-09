# TwigSpreadsheetBundle

[![Build Status](https://github.com/recranet/TwigSpreadsheetBundle/actions/workflows/php.yml/badge.svg?branch=master)](https://github.com/recranet/TwigSpreadsheetBundle/actions)

This Symfony bundle integrates PhpSpreadsheet into Symfony using Twig.

## Features

 * Easy to use Twig integration including ``macro`` and ``include`` support
 * Use existing spreadsheet files as templates. The easiest way to customize fonts, colors, etc.
 * ...

## Supported output formats

The supported output formats are directly based on the capabilities of PhpSpreadsheet.

 * Open Document Format/OASIS (.ods)
 * Office Open XML (.xlsx) Excel 2007 and above
 * BIFF 8 (.xls) Excel 97 and above
 * CSV
 * PDF (using DOMPDF, TCPDF or mPDF)

## Software requirements

The following software is required to use PhpSpreadsheet/TwigSpreadsheetBundle.

**Required by this bundle:**

 * PHP 8.2 or newer
 * Symfony 7.4 or 8.0 or newer
 * Twig 3.21 or newer

**Required by PhpSpreadsheet:**

 * PHP extension php_zip enabled
 * PHP extension php_xml enabled
 * PHP extension php_fileinfo enabled
 * PHP extension php_gd2 enabled (optional, but required for exact calculation of the column width)

## Documentation

The source of the documentation is stored in the Resources/doc/ folder in this bundle:

[Resources/doc/index.rst](https://github.com/Recranet/TwigSpreadsheetBundle/blob/master/src/Resources/doc/index.rst)

You can find a prettier version on [readthedocs.org](httsp://readthedocs.org):

[https://twigspreadsheetbundle.readthedocs.org](https://twigspreadsheetbundle.readthedocs.org/)

## Installation

All the installation instructions are located in the documentation.

## Testing

`tools/test-matrix.sh` runs the PHPUnit matrix of the GitHub Actions workflow
locally, in a Docker container per PHP version:

```bash
tools/test-matrix.sh                        # the whole matrix
tools/test-matrix.sh 8.3                    # one PHP version, both dependency sets
tools/test-matrix.sh 8.3 lowest             # one combination
tools/test-matrix.sh 8.3 lowest tests/Twig  # further arguments go to simple-phpunit
```

Unless a single combination is selected, the run also covers `tests/Twig/Pdf`
against dompdf, mPDF and TCPDF on the lowest supported PHP version, as the
workflow does. Each combination installs into its own vendor directory,
composer.json and composer.lock under `var/docker/`, so the checkout's own
`vendor/`, `composer.json` and `composer.lock` stay as they are.

## License

This bundle is under the MIT license. See the complete license in the bundle:

[Resources/meta/LICENSE](https://github.com/Recranet/TwigSpreadsheetBundle/blob/master/LICENSE)
