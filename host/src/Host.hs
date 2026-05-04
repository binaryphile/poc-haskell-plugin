module Main where

import Control.Exception (SomeException, evaluate, try)
import Control.Monad (forM_, when)
import Foreign.StablePtr
import Foreign.C.Types
import Foreign.Ptr (FunPtr, nullFunPtr, castFunPtr)
import System.Posix.DynamicLinker
import System.Environment (getArgs)
import System.Exit (exitFailure)
import System.IO (hPutStrLn, stderr)
import PluginAPI

foreign import ccall "dynamic"
    mkApiVersion :: FunPtr (IO CInt) -> IO CInt

foreign import ccall "dynamic"
    mkPluginInit :: FunPtr (IO (StablePtr [Check])) -> IO (StablePtr [Check])

main :: IO ()
main = do
    args <- getArgs
    let pluginPath = case args of
            (p:_) -> p
            []    -> "./libplugin.so"

    putStrLn $ "Loading plugin: " ++ pluginPath

    -- Load plugin
    dl <- dlopen pluginPath [RTLD_NOW]

    -- Version check
    versionFP <- dlsym dl "plugin_api_version"
    when (versionFP == nullFunPtr) $ die "plugin_api_version symbol not found"
    pluginVersion <- mkApiVersion (castFunPtr versionFP)
    let hostVersion = fromIntegral apiVersion :: CInt
    when (pluginVersion /= hostVersion) $
        die $ "API version mismatch: host=" ++ show hostVersion
              ++ " plugin=" ++ show pluginVersion
    putStrLn $ "API version: " ++ show pluginVersion ++ " (ok)"

    -- Load checks
    initFP <- dlsym dl "plugin_init"
    when (initFP == nullFunPtr) $ die "plugin_init symbol not found"
    checksPtr <- mkPluginInit (castFunPtr initFP)
    checks <- deRefStablePtr checksPtr
    putStrLn $ "Loaded " ++ show (length checks) ++ " check(s)"

    -- Run checks
    let script = "rm -rf /"
    putStrLn $ "Checking script: " ++ show script
    forM_ checks $ \c -> do
        result <- try (evaluate (checkRun c script))
                  :: IO (Either SomeException (Maybe String))
        case result of
            Right (Just msg) -> putStrLn $ "  [" ++ checkName c ++ "] " ++ msg
            Right Nothing    -> putStrLn $ "  [" ++ checkName c ++ "] (ok)"
            Left ex          -> hPutStrLn stderr $
                "  [" ++ checkName c ++ "] PLUGIN ERROR: " ++ show ex

    -- Cleanup
    freeStablePtr checksPtr
    -- NOTE: dlclose is NOT safe for Haskell .so (GC references may persist)

die :: String -> IO a
die msg = hPutStrLn stderr ("FATAL: " ++ msg) >> exitFailure
