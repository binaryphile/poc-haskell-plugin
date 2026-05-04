module PluginAPI (
    Check(..),
    apiVersion
) where

apiVersion :: Int
apiVersion = 1

data Check = Check {
    checkName :: String,
    checkCode :: Int,
    checkRun  :: String -> Maybe String
}
