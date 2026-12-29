# Never touch the user's own folder of saved files.
withr::local_options(carbondata.cache_dir = withr::local_tempdir(.local_envir = testthat::teardown_env()),
                     .local_envir = testthat::teardown_env())
