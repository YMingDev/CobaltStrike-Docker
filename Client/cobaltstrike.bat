java -XX:ParallelGCThreads=4 -XX:+AggressiveHeap -XX:+UseParallelGC -javaagent:CSAgent.jar=CSAgent.properties -javaagent:uHook.jar -Duser.language=en -jar cobaltstrike-client.jar
