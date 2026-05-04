{-# LANGUAGE ForeignFunctionInterface #-}
module Plugin where

import Foreign.StablePtr
import Foreign.C.Types
import Data.List (isInfixOf)
import PluginAPI

foreign export ccall plugin_api_version :: IO CInt
foreign export ccall plugin_init :: IO (StablePtr [Check])

plugin_api_version :: IO CInt
plugin_api_version = return (fromIntegral apiVersion)

plugin_init :: IO (StablePtr [Check])
plugin_init = newStablePtr
    [ Check "example-rm-check" 9099 $ \script ->
        if "rm " `isInfixOf` script
        then Just "SC9099: rm with arguments detected"
        else Nothing
    ]
